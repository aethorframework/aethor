# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Runtime::Docker::Engine do
  let(:scope) { described_class::SCOPE }
  let(:os_key) { :linux }
  let(:probe) { Struct.new(:success, :stdout, :stderr).new(false, "", "Cannot connect to the Docker daemon") }

  before do
    allow(Aethor::Support::HostOs).to receive(:os_key).and_return(os_key)
    allow(Aethor::Support::ProcessRunner).to receive(:capture).and_return(probe)
  end

  describe ".availability" do
    context "when docker info succeeds" do
      let(:probe) { Struct.new(:success, :stdout, :stderr).new(true, "", "") }

      it "reports the engine as available" do
        expect(described_class.availability).to eq(Aethor::Pipeline::Runtime::AvailabilityResult.ok)
      end

      it "probes with docker info" do
        described_class.availability
        expect(Aethor::Support::ProcessRunner).to have_received(:capture).with("docker", "info")
      end
    end

    context "when the daemon cannot be reached" do
      it "reports daemon_unavailable with its message" do
        expect(described_class.availability).to have_attributes(
          available?: false,
          reason: :daemon_unavailable,
          message: I18n.t("#{scope}.daemon_unavailable"),
        )
      end

      it "gives the Linux resolution on Linux" do
        expect(described_class.availability.resolution).to eq(I18n.t("#{scope}.daemon_unavailable_resolution.linux"))
      end
    end

    context "when the daemon cannot be reached on macOS" do
      let(:os_key) { :macos }

      it "gives the macOS resolution" do
        expect(described_class.availability.resolution).to eq(I18n.t("#{scope}.daemon_unavailable_resolution.macos"))
      end
    end

    context "when access to the Docker socket is denied" do
      let(:probe) do
        Struct.new(:success, :stdout, :stderr).new(false, "", "permission denied while trying to connect")
      end

      it "reports daemon_permission_denied with its message" do
        expect(described_class.availability).to have_attributes(
          reason: :daemon_permission_denied,
          message: I18n.t("#{scope}.daemon_permission_denied"),
        )
      end

      it "gives the permission resolution for the host OS" do
        expect(described_class.availability.resolution)
          .to eq(I18n.t("#{scope}.daemon_permission_denied_resolution.linux"))
      end
    end
  end
end
