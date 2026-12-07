# frozen_string_literal: true

require "tmpdir"
require "aethor/pipeline/runtime/platform_stack"

RSpec.describe Aethor::Pipeline::Runtime::PlatformStack::ComposeInspector do
  let(:dir) { Dir.mktmpdir("aethor-compose") }
  let(:compose_file) { File.join(dir, "compose.yml") }
  let(:runtime_available) { true }
  let(:registry_result) { runtime::StatusResult.new(true, "web   Up 2 minutes", :docker) }

  def runtime = Aethor::Pipeline::Runtime

  def registry = runtime::Registry

  def probe = Aethor::Pipeline::Runtime::PlatformStack::RuntimeProbe

  before do
    File.write(compose_file, "services: {}\n")
    allow(probe).to receive_messages(available?: runtime_available, runtime_id: :docker)
    allow(runtime::Discovery).to receive(:default_compose_path).and_return(Pathname(compose_file))
    allow(registry).to receive(:call).and_return(registry_result)
  end

  after do
    FileUtils.remove_entry(dir)
  end

  describe ".status" do
    context "when the registry succeeds" do
      subject(:result) { described_class.status(service: "web") }

      before do
        result
      end

      it { is_expected.to eq([:ok, "web   Up 2 minutes"]) }

      it "sends a StatusRequest for the artifact" do
        expect(registry)
          .to have_received(:call)
          .with(:docker, runtime::StatusRequest.new(artifact_path: compose_file, service: "web"))
      end
    end

    it "reports :failed when the registry result is unsuccessful" do
      allow(registry).to receive(:call).and_return(runtime::StatusResult.new(false, "", :docker))
      expect(described_class.status).to eq(:failed)
    end

    it "reports :failed when the registry returns nothing" do
      allow(registry).to receive(:call).and_return(nil)
      expect(described_class.status).to eq(:failed)
    end

    context "when the artifact is missing" do
      subject(:result) { described_class.status }

      before do
        FileUtils.rm_f(compose_file)
        result
      end

      it { is_expected.to eq(:missing) }

      it "does not call the registry" do
        expect(registry).not_to have_received(:call)
      end
    end

    context "when the runtime is unavailable" do
      let(:runtime_available) { false }

      it "reports :unavailable" do
        expect(described_class.status).to eq(:unavailable)
      end
    end
  end

  describe ".running?" do
    it "is true when a service line says Up" do
      expect(described_class.running?).to be(true)
    end

    it "is false when no line reports a running service" do
      allow(registry).to receive(:call).and_return(runtime::StatusResult.new(true, "web   Exited (1)", :docker))
      expect(described_class.running?).to be(false)
    end

    it "is false when status is not an array" do
      allow(probe).to receive(:available?).and_return(false)
      expect(described_class.running?).to be(false)
    end
  end

  describe ".logs" do
    let(:registry_result) { runtime::LogsResult.new(true, "line one", :docker) }

    it "defaults to follow mode" do
      described_class.logs(service: "web")
      expect(registry)
        .to have_received(:call)
        .with(:docker, runtime::LogsRequest.new(artifact_path: compose_file, service: "web", mode: :follow))
    end

    context "with snapshot mode" do
      subject(:result) { described_class.logs(mode: :snapshot) }

      before do
        result
      end

      it { is_expected.to eq([:ok, "line one"]) }

      it "requests a snapshot" do
        expect(registry)
          .to have_received(:call)
          .with(:docker, runtime::LogsRequest.new(artifact_path: compose_file, service: nil, mode: :snapshot))
      end
    end
  end

  describe ".exec and .shell" do
    let(:registry_result) { runtime::ExecuteResult.new(true, :exec, :docker) }

    context "with exec" do
      subject(:result) { described_class.exec(service: "web", command: %w[ls -l]) }

      before do
        result
      end

      it { is_expected.to eq(:ok) }

      it "streams stdio" do
        expect(registry).to have_received(:call).with(
          :docker,
          runtime::ExecRequest.new(artifact_path: compose_file, mode: :stream, service: "web", command: %w[ls -l]),
        )
      end
    end

    context "with shell" do
      subject(:result) { described_class.shell(service: "web", command: ["sh"]) }

      before do
        result
      end

      it { is_expected.to eq(:ok) }

      it "allocates a tty" do
        expect(registry).to have_received(:call).with(
          :docker,
          runtime::ExecRequest.new(artifact_path: compose_file, mode: :tty, service: "web", command: ["sh"]),
        )
      end
    end

    it "reports :failed when the command fails" do
      allow(registry).to receive(:call).and_return(runtime::ExecuteResult.new(false, :exec, :docker))
      expect(described_class.exec(service: "web", command: ["ls"])).to eq(:failed)
    end
  end
end
