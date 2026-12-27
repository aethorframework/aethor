# frozen_string_literal: true

require "aethor/pipeline/observability/selection"
require_relative "graph_fixture"

RSpec.describe Aethor::Pipeline::Observability::Selection do
  let(:prometheus) { Aethor::Adapters::Registry.default_adapter(:metrics) }

  describe ".for" do
    context "without observability modules" do
      it "selects the default adapter of each kind" do
        expect(described_class.for(%w[postgres]).module_names).to eq(%w[prometheus grafana otel jaeger])
      end
    end

    context "with another metrics adapter running" do
      let(:victoria) { class_double(prometheus, module_name: "victoria") }

      before do
        allow(Aethor::Adapters::Registry).to receive(:all).and_call_original
        allow(Aethor::Adapters::Registry).to receive(:all).with(:metrics).and_return([prometheus, victoria])
      end

      it "selects it" do
        expect(described_class.for(%w[victoria grafana]).module_name(:metrics)).to eq("victoria")
      end
    end
  end

  describe ".of" do
    let(:graph) { PlatformSpecSupport::GraphFixture.new(modules: %w[prometheus postgres], services: {}).graph }

    it "selects from the graph's modules" do
      expect(described_class.of(graph).metrics).to eq(prometheus)
    end
  end

  describe "#running?" do
    subject(:selection) { described_class.for([]) }

    let(:graph) { PlatformSpecSupport::GraphFixture.new(modules: %w[prometheus], services: {}).graph }

    it "is true for a kind the graph runs" do
      expect(selection.running?(graph, :metrics)).to be(true)
    end

    it "is false for a kind the graph does not run" do
      expect(selection.running?(graph, :tracing)).to be(false)
    end
  end
end
