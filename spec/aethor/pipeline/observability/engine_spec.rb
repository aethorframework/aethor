# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Observability::Engine do
  let(:observability) { Aethor::Pipeline::Observability }
  let(:graph) { instance_double(Aethor::Pipeline::Graph::Graph) }

  describe ".validate" do
    before do
      allow(observability::Validator).to receive(:validate).with(graph).and_return(errors)
    end

    context "without validation errors" do
      let(:errors) { [] }

      it "returns nothing" do
        expect(described_class.validate(graph)).to be_nil
      end
    end

    context "with validation errors" do
      let(:errors) { ["no scrape target"] }

      it "raises an ObservabilityError carrying the messages" do
        expect { described_class.validate(graph) }
          .to raise_error(observability::ObservabilityError, "no scrape target")
      end
    end
  end

  describe ".provision_configs" do
    it "returns what the config writer returns for the graph" do
      allow(observability::ConfigWriter).to receive(:write).with(graph:).and_return(true)
      expect(described_class.provision_configs(graph:)).to be(true)
    end
  end

  describe ".wire_compose" do
    let(:compose) { { "services" => {} } }

    before do
      allow(observability::ConfigWriter).to receive(:write)
      allow(observability::MetricsWiring).to receive(:apply).and_return(:with_metrics)
      allow(observability::TracingWiring).to receive(:apply).and_return(:with_tracing)
    end

    it "returns the compose after metrics and tracing wiring" do
      expect(described_class.wire_compose(compose:, graph:)).to eq(:with_tracing)
    end

    it "writes the configs for the graph" do
      described_class.wire_compose(compose:, graph:)
      expect(observability::ConfigWriter).to have_received(:write).with(graph:)
    end

    it "wires metrics into the original compose" do
      described_class.wire_compose(compose:, graph:)
      expect(observability::MetricsWiring).to have_received(:apply).with(compose, graph:)
    end

    it "wires tracing into the metrics-wired compose" do
      described_class.wire_compose(compose:, graph:)
      expect(observability::TracingWiring).to have_received(:apply).with(:with_metrics, graph:)
    end
  end
end
