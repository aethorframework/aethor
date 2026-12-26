# frozen_string_literal: true

require "aethor/adapters/runtime/docker/docker_engine"

RSpec.describe Aethor::Adapters::Runtime::Docker::DockerEngine do
  let(:ok_probe) { runtime::AvailabilityResult.ok }
  let(:os_key) { :linux }
  let(:runtime_name) { "docker" }
  let(:availability) { [probe] }

  def runtime = Aethor::Pipeline::Runtime

  def probe(reason: :daemon, message: "Engine is down.")
    runtime::AvailabilityResult.unavailable(reason:, message:, resolution: ["Start it."])
  end

  before do
    allow(Aethor::Support::HostOs).to receive(:os_key).and_return(os_key)
    allow(runtime::PlatformStack).to receive(:runtime_name).and_return(runtime_name)
    allow(Aethor::Adapters::Runtime::Docker::Engine).to receive(:availability).and_return(*availability)
    allow(Aethor::Host::ToolInstaller).to receive(:entries).and_return([])
  end

  describe ".non_interactive_start?" do
    it { expect(described_class).to be_non_interactive_start }

    context "when on macOS" do
      let(:os_key) { :macos }

      it { expect(described_class).not_to be_non_interactive_start }
    end
  end

  describe ".resolution_os_key" do
    it { expect(described_class.resolution_os_key).to eq(:linux) }

    context "when on macOS" do
      let(:os_key) { :macos }

      it { expect(described_class.resolution_os_key).to eq(:macos) }
    end
  end

  describe ".docker_runtime?" do
    it { expect(described_class).to be_docker_runtime }

    context "with another runtime" do
      let(:runtime_name) { "podman" }

      it { expect(described_class).not_to be_docker_runtime }
    end

    it "is true when the runtime cannot be resolved" do
      allow(runtime::PlatformStack).to receive(:runtime_name).and_raise(runtime::RuntimeError.new("no runtime"))
      expect(described_class).to be_docker_runtime
    end
  end

  describe ".permission_denied?" do
    it { expect(described_class.permission_denied?(probe(reason: :daemon_permission_denied))).to be(true) }
    it { expect(described_class.permission_denied?(probe)).to be(false) }
  end

  describe ".consent_needed?" do
    it { expect(described_class).to be_consent_needed }

    context "when the engine answers" do
      let(:availability) { [ok_probe] }

      it { expect(described_class).not_to be_consent_needed }
    end

    context "when the socket is not readable" do
      let(:availability) { [probe(reason: :daemon_permission_denied)] }

      it { expect(described_class).not_to be_consent_needed }
    end

    context "with another runtime" do
      let(:runtime_name) { "podman" }

      it { expect(described_class).not_to be_consent_needed }
    end

    context "when the OS cannot start the engine" do
      let(:os_key) { :windows }

      it { expect(described_class).not_to be_consent_needed }
    end
  end

  describe ".prompt_message" do
    it { expect(described_class.prompt_message).to eq(I18n.t("#{described_class::SCOPE}.prompt.linux")) }
  end

  describe ".ensure_engine" do
    def status(start = nil) = described_class.ensure_engine(start: start.equal?(:start)).status

    it "does nothing for another runtime" do
      allow(runtime::PlatformStack).to receive(:runtime_name).and_return("podman")
      expect(status).to eq(:not_applicable)
    end

    context "when the engine answers" do
      let(:availability) { [ok_probe] }

      it { expect(status).to eq(:ok) }
    end

    context "when the socket is not readable" do
      let(:availability) { [probe(reason: :daemon_permission_denied)] }

      it { expect(status).to eq(:permission_denied) }
    end

    context "when the engine is down and no start was asked for" do
      it { expect(status).to eq(:skipped) }
    end

    context "when a start was asked for" do
      let(:availability) { [probe, ok_probe] }

      before do
        allow(Aethor::Support::ProcessRunner).to receive(:call_interactive).and_return(true)
      end

      it "starts the systemd unit on Linux" do
        status(:start)
        expect(Aethor::Support::ProcessRunner)
          .to have_received(:call_interactive)
          .with("sudo", "systemctl", "enable", "--now", "docker")
      end

      it { expect(status(:start)).to eq(:started) }
    end

    context "when Docker Desktop is opened on macOS" do
      let(:os_key) { :macos }
      let(:availability) { [probe, ok_probe] }

      before do
        allow(Aethor::Support::ProcessRunner).to receive(:call).and_return(true)
      end

      it "opens the app" do
        status(:start)
        expect(Aethor::Support::ProcessRunner).to have_received(:call).with("open", "-a", "Docker")
      end
    end

    context "when the engine never answers" do
      let(:availability) { [probe] }

      before do
        allow(Aethor::Support::ProcessRunner).to receive(:call_interactive).and_return(true)
        allow(Process).to receive(:clock_gettime).and_return(0, 0, 1_000)
        allow(described_class::ProviderStart).to receive(:sleep)
      end

      it { expect(status(:start)).to eq(:failed) }
    end
  end

  describe ".start_question" do
    it "asks nothing while no start is needed" do
      allow(described_class).to receive(:consent_needed?).and_return(false)
      expect(described_class.start_question).to be_nil
    end

    it "asks to start the engine when it can" do
      allow(described_class).to receive(:consent_needed?).and_return(true)
      expect(described_class.start_question).to eq(described_class.prompt_message)
    end
  end

  describe ".unattended_start?" do
    it "starts without a person only where the OS allows it" do
      allow(described_class).to receive_messages(consent_needed?: true, non_interactive_start?: false)
      expect(described_class).not_to be_unattended_start
    end
  end

  describe ".socket_guidance" do
    it "is the Docker group guidance" do
      expect(described_class.socket_guidance).to eq(Aethor::Adapters::Runtime::Docker::SocketGuidance)
    end
  end
end
