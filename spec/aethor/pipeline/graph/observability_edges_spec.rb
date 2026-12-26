# frozen_string_literal: true

require "aethor/pipeline/graph/assembly"
require "aethor/pipeline/graph/observability_edges"
require "aethor/pipeline/observability/selection"

RSpec.describe Aethor::Pipeline::Graph::ObservabilityEdges do
  subject(:edges) do
    described_class.new(assembly:, selection: Aethor::Pipeline::Observability::Selection.for(modules)).add
    assembly.edges.map { |edge| [edge.from_id, edge.kind, edge.to_id] }
  end

  let(:assembly) { Aethor::Pipeline::Graph::Assembly.new(Struct.new(:modules).new(modules)) }

  context "with metrics and dashboards" do
    let(:modules) { %w[prometheus grafana postgres] }

    let(:expected) do
      [
        ["module:prometheus", :scrapes, "service:prometheus"],
        ["module:grafana", :visualizes, "module:prometheus"],
      ]
    end

    it { is_expected.to eq(expected) }
  end

  context "with the collector" do
    let(:modules) { %w[otel jaeger postgres] }

    it "exports the traces and collects those of the other modules" do
      expect(edges).to eq([["module:otel", :exports, "module:jaeger"], ["service:postgres", :collects, "module:otel"]])
    end
  end

  context "without observability modules" do
    let(:modules) { %w[postgres] }

    it { is_expected.to be_empty }
  end
end
