# frozen_string_literal: true

require "aethor/pipeline/bound_adapters"

RSpec.describe Aethor::Pipeline::BoundAdapters do
  let(:postgres) { Aethor::Adapters::Capabilities::Database::Postgres }

  def graph(modules)
    payload = Struct.new(:modules).new(modules)
    instance_double(Aethor::Pipeline::Graph::Graph).tap do |graph|
      allow(graph).to receive(:node) { |id| id == "capability:database" ? Struct.new(:payload).new(payload) : nil }
    end
  end

  describe ".for" do
    it "is the adapter of the module the graph binds" do
      expect(described_class.for(:database, graph: graph(["postgres"]))).to eq(postgres)
    end

    it "is the default adapter when the graph binds no module" do
      expect(described_class.for(:database, graph: graph([]))).to eq(postgres)
    end

    it "is the default adapter when no adapter stands for the module" do
      expect(described_class.for(:database, graph: graph(["mysql"]))).to eq(postgres)
    end

    it "is the default adapter when there is no workspace to ask" do
      allow(described_class).to receive(:current_graph).and_return(nil)
      expect(described_class.for(:database)).to eq(postgres)
    end
  end
end
