# frozen_string_literal: true

require "tmpdir"
require "yaml"
require_relative "graph_fixture"

RSpec.describe Aethor::Pipeline::Observability::ConfigWriter do
  let(:tmp) { Pathname(Dir.mktmpdir("obs-config")) }
  let(:modules) { [] }
  let(:services) { {} }
  let(:graph) { PlatformSpecSupport::GraphFixture.new(modules:, services:).graph }

  def config_dir = tmp.join("observability")

  before do
    allow(Aethor::Pipeline::Rendering::Schema).to receive(:output_dir).and_return(tmp.to_s)
  end

  after do
    FileUtils.remove_entry(tmp)
  end

  describe ".dump_yaml" do
    it "dumps symbol keys as plain string keys" do
      expect(described_class.dump_yaml({ a: { b: 1 } })).to eq("---\na:\n  b: 1\n")
    end
  end

  describe ".write" do
    def written = described_class.write(graph:)

    context "without an observability module" do
      it { expect(written).to be(false) }

      it "writes nothing" do
        written
        expect(config_dir).not_to exist
      end
    end

    context "with prometheus and a scrape target" do
      let(:modules) { %w[prometheus] }
      let(:services) { { "prometheus" => 9090 } }

      let(:configs) do
        [
          {
            "job_name" => "prometheus",
            "static_configs" => [{ "targets" => ["prometheus:9090"] }],
            "metrics_path" => "/metrics",
          }
        ]
      end

      def scrape_configs = YAML.safe_load_file(config_dir.join("prometheus.yml"))["scrape_configs"]

      it { expect(written).to be(true) }

      it "writes the prometheus scrape config" do
        written
        expect(scrape_configs).to eq(configs)
      end

      it "replaces a directory left at the config path by a docker bind mount" do
        config_dir.join("prometheus.yml").mkpath
        written
        expect(config_dir.join("prometheus.yml")).to be_file
      end
    end

    context "with prometheus but no scrape targets" do
      let(:modules) { %w[prometheus] }

      it { expect(written).to be(false) }

      it "writes nothing" do
        written
        expect(config_dir.join("prometheus.yml")).not_to exist
      end
    end

    context "with grafana" do
      let(:modules) { %w[grafana] }

      def datasource_file = config_dir.join("grafana", "provisioning", "datasources", "prometheus.yml")

      it { expect(written).to be(true) }

      it "writes the Prometheus datasource" do
        written
        expect(YAML.safe_load_file(datasource_file)["datasources"].first)
          .to include("name" => "Prometheus", "url" => "http://prometheus:9090", "isDefault" => true)
      end
    end

    context "with otel tracing" do
      let(:modules) { %w[otel] }

      def config = YAML.safe_load_file(config_dir.join("otel-collector.yml"))

      before do
        written
      end

      it { expect(written).to be(true) }

      it "writes the collector config exporting to jaeger" do
        expect(config.dig("exporters", "otlp", "endpoint")).to eq("jaeger:4317")
      end

      it "wires the traces pipeline" do
        expect(config.dig("service", "pipelines", "traces")).to eq("receivers" => %w[otlp], "exporters" => %w[otlp])
      end
    end
  end
end
