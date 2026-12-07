# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Rendering::Engine do
  describe ".render_defaults" do
    let(:graph) { instance_double(Aethor::Pipeline::Graph::Graph) }
    let(:module_binding) { :bound }
    let(:artifact) { :artifact }

    def skip_request
      Aethor::Pipeline::Rendering::RenderRequest
        .new(module_binding:, output: "o.yml", tls: Aethor::Pipeline::Networking::TlsMode::SKIP)
    end

    before do
      allow(Aethor::Pipeline::Graph::Builder).to receive(:build_defaults).and_return(graph)
      allow(Aethor::Pipeline::Graph::Validator).to receive(:validate).with(graph).and_return([])
      allow(Aethor::Pipeline::Networking::Engine).to receive(:validate)
      allow(Aethor::Pipeline::Observability::Engine).to receive(:validate)
      allow(Aethor::Pipeline::Modules::Registry).to receive(:load).and_return(:modules)
      allow(Aethor::Pipeline::Modules::Binder).to receive(:bind).with(graph:, registry: :modules)
        .and_return(module_binding)
      allow(Aethor::Pipeline::Rendering::Registry).to receive(:render).and_return(artifact)
    end

    it "returns the rendered artifact" do
      expect(described_class.render_defaults(output: "o.yml", tls: :skip)).to eq(artifact)
    end

    it "forwards the tls mode as a coerced TlsMode in the RenderRequest" do
      described_class.render_defaults(output: "o.yml", tls: :skip)
      expect(Aethor::Pipeline::Rendering::Registry)
        .to have_received(:render)
        .with(Aethor::Pipeline::Rendering::Schema::RENDERER_DOCKER_COMPOSE, skip_request)
    end

    it "defaults to PROVISION" do
      described_class.render_defaults
      expect(Aethor::Pipeline::Rendering::Registry)
        .to have_received(:render)
        .with(anything, have_attributes(tls: Aethor::Pipeline::Networking::TlsMode::PROVISION))
    end

    it "raises RenderError when graph validation fails" do
      allow(Aethor::Pipeline::Graph::Validator).to receive(:validate).with(graph).and_return(["bad graph"])
      expect { described_class.render_defaults }.to raise_error(Aethor::Pipeline::Rendering::RenderError)
    end
  end
end
