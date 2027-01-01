# frozen_string_literal: true

require "tmpdir"

require_relative "compose_platform_context"

RSpec.describe Aethor::Pipeline::Runtime::Engine do
  include_context "with platform compose elsewhere"

  let(:runtime) { Aethor::Pipeline::Runtime }
  let(:dir) { Pathname(Dir.mktmpdir) }
  let(:artifact) { dir.join("compose.yml") }
  let(:graph_class) { Struct.new(:found) { def node(_id) = found } }
  let(:execute_result) { runtime::ExecuteResult.new(true, :down, :podman) }

  before do
    node = Struct.new(:payload).new(Struct.new(:implementation).new("podman"))
    graph = graph_class.new(node)
    allow(Aethor::Pipeline::Graph::Builder).to receive(:build_defaults).and_return(graph)
    allow(runtime::Registry).to receive(:call).and_return(execute_result)
    allow(Aethor::Pipeline::Rendering::Engine).to receive(:render_defaults) do |output:, **|
      Struct.new(:path, :content).new(output.to_s, "services: {}\n")
    end
  end

  after do
    FileUtils.remove_entry(dir)
  end

  describe ".execute_defaults" do
    context "when the artifact exists" do
      before do
        artifact.write("services: {}\n")
      end

      it "returns the result of the runtime from the platform graph" do
        expect(described_class.execute_defaults(action: :down, artifact_path: artifact)).to eq(execute_result)
      end

      it "runs the request on that runtime with the services and artifact path" do
        described_class.execute_defaults(action: :down, services: %w[web], artifact_path: artifact)
        expect(runtime::Registry).to have_received(:call).with(
          :podman,
          runtime::ExecuteRequest.new(action: :down, services: %w[web], artifact_path: artifact.to_s, volumes: :keep),
        )
      end

      it "does not render when the action does not refresh" do
        described_class.execute_defaults(action: :down, artifact_path: artifact)
        expect(Aethor::Pipeline::Rendering::Engine).not_to have_received(:render_defaults)
      end

      it "re-renders for an action that refreshes" do
        described_class.execute_defaults(action: :up, artifact_path: artifact)
        expect(Aethor::Pipeline::Rendering::Engine)
          .to have_received(:render_defaults)
          .with(output: artifact, tls: :provision)
      end
    end

    context "with stack listeners" do
      before do
        artifact.write("services: {}\n")
        allow(Aethor::Extensions).to receive(:stack_listeners).and_return([:listener])
        allow(Aethor::Extensions::StackEvents).to receive(:around).and_call_original
      end

      it "runs the action through them" do
        described_class.execute_defaults(action: :up, services: %w[web], artifact_path: artifact)
        expect(Aethor::Extensions::StackEvents).to have_received(:around).with(:up, %w[web], [:listener])
      end
    end

    context "when the artifact is missing" do
      it "renders and writes it before running" do
        described_class.execute_defaults(action: :down, artifact_path: artifact)
        expect(artifact.read).to eq("services: {}\n")
      end
    end

    context "when the platform graph has no runtime node" do
      before do
        allow(Aethor::Pipeline::Graph::Builder).to receive(:build_defaults).and_return(graph_class.new(nil))
      end

      it "raises a runtime error" do
        expect { described_class.execute_defaults(action: :down, artifact_path: artifact) }
          .to raise_error(runtime::RuntimeError, /runtime node missing/)
      end
    end
  end

  describe ".refresh_defaults" do
    before do
      artifact.write("old")
    end

    it "re-renders the artifact and returns the runtime id with its reference" do
      expect(described_class.refresh_defaults(artifact_path: artifact))
        .to eq([:podman, runtime::ArtifactRef.new(kind: runtime::Schema::ARTIFACT_DOCKER_COMPOSE, path: artifact.to_s)])
    end

    it "overwrites the file with the rendered content" do
      described_class.refresh_defaults(artifact_path: artifact)
      expect(artifact.read).to eq("services: {}\n")
    end

    it "records beside it what it was rendered from" do
      allow(runtime::RenderInputs).to receive(:record)
      described_class.refresh_defaults(artifact_path: artifact)
      expect(runtime::RenderInputs).to have_received(:record).with(artifact)
    end
  end

  describe ".exec_request" do
    def request = runtime::ExecRequest.new(artifact_path: artifact, service: "web", command: %w[ls], mode: :capture)

    before do
      artifact.write("services: {}\n")
    end

    it "returns the result of the runtime" do
      expect(described_class.exec_request(request)).to eq(execute_result)
    end

    it "runs the request with the resolved artifact path" do
      described_class.exec_request(request)
      expect(runtime::Registry).to have_received(:call).with(:podman, request.with(artifact_path: artifact.to_s))
    end
  end
end
