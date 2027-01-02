# frozen_string_literal: true

require "aethor/interactors/steps/profile/switch"

RSpec.describe Aethor::Interactors::Steps::Profile::Switch do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:profiles) { Aethor::Pipeline::Pack::ActiveProfile }

  def lock_refresh = Aethor::Interactors::Steps::Workspace::Lock

  before do
    allow(Aethor::Pipeline::ProductRoot).to receive(:require_pack!).and_return("/acme")
    allow(Aethor::Pipeline::Pack::Loader).to receive(:load).and_return(double(local_configuration: :stage))
    allow(profiles).to receive(:switch!).and_return("minimal")
    allow(lock_refresh).to receive(:refresh)
  end

  context "without a profile name" do
    it "fails with the message" do
      expect(described_class.call(shell:, profile: " ").error)
        .to eq(I18n.t("interactors.steps.profile.switch.missing"))
    end
  end

  context "with a profile name" do
    before do
      described_class.call(shell:, profile: "minimal")
    end

    it "selects it" do
      expect(profiles).to have_received(:switch!).with("/acme", "minimal", configuration: :stage)
    end

    it "refreshes aethor.lock" do
      expect(lock_refresh).to have_received(:refresh)
    end
  end

  it_behaves_like "a verb that holds the workspace lock" do
    let(:act) { -> { described_class.call(shell:, profile: "minimal") } }
    let(:writer) { profiles }
    let(:write) { :switch! }
  end
end
