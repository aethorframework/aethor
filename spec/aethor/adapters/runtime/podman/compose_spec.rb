# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Runtime::Podman::Compose do
  let(:scope) { described_class::SCOPE }

  before do
    allow(Aethor::Support::CommandCheck)
      .to receive(:new)
      .with("podman-compose")
      .and_return(instance_double(Aethor::Support::CommandCheck, passes?: installed))
  end

  context "when podman-compose is installed" do
    let(:installed) { true }

    it { expect(described_class.availability).to eq(Aethor::Pipeline::Runtime::AvailabilityResult.ok) }
  end

  context "when podman-compose is missing" do
    let(:installed) { false }

    it "reports it with its resolution" do
      expect(described_class.availability).to have_attributes(
        reason: :compose_unavailable,
        message: I18n.t("#{scope}.unavailable"),
        resolution: I18n.t("#{scope}.resolution"),
      )
    end
  end
end
