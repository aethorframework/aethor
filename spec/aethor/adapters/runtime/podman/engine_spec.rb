# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Runtime::Podman::Engine do
  let(:scope) { described_class::SCOPE }
  let(:success) { true }
  let(:probe) { Struct.new(:success, :stdout, :stderr).new(success, "", "") }

  before do
    allow(Aethor::Support::ProcessRunner).to receive(:capture).and_return(probe)
  end

  describe ".availability" do
    context "when podman info succeeds" do
      it "reports the engine as available" do
        expect(described_class.availability).to eq(Aethor::Pipeline::Runtime::AvailabilityResult.ok)
      end

      it "probes with podman info" do
        described_class.availability
        expect(Aethor::Support::ProcessRunner).to have_received(:capture).with("podman", "info")
      end
    end

    context "when podman info fails" do
      let(:success) { false }

      it "reports daemon_unavailable with its message" do
        expect(described_class.availability).to have_attributes(
          available?: false,
          reason: :daemon_unavailable,
          message: I18n.t("#{scope}.daemon_unavailable"),
        )
      end

      it "gives the daemon resolution" do
        expect(described_class.availability.resolution).to eq(I18n.t("#{scope}.daemon_resolution"))
      end
    end
  end
end
