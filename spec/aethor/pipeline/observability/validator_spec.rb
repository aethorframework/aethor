# frozen_string_literal: true

require "aethor/pipeline/observability/validator"
require_relative "graph_fixture"

RSpec.describe Aethor::Pipeline::Observability::Validator do
  subject(:errors) { described_class.validate(graph) }

  let(:graph) { PlatformSpecSupport::GraphFixture.new(modules:, services: {}).graph }

  context "with the metrics module and nothing to scrape" do
    let(:modules) { %w[prometheus] }

    it { is_expected.to eq(["prometheus must scrape at least one target"]) }
  end

  context "with dashboards that read no metrics" do
    let(:modules) { %w[grafana] }

    it { is_expected.to eq(["grafana must visualize prometheus metrics"]) }
  end

  context "with a collector that exports nowhere" do
    let(:modules) { %w[otel] }

    it { is_expected.to eq(["otel must export traces to jaeger"]) }
  end

  context "without observability modules" do
    let(:modules) { %w[postgres] }

    it { is_expected.to eq([]) }
  end
end
