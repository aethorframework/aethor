# frozen_string_literal: true

require "aethor/interactors/steps/profile/persist"

# A failure is printed once, by the command that runs the interactor (Cli::Concerns::Execution).
RSpec.describe Aethor::Interactors::Steps::Profile::Persist do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }

  context "without a profile name" do
    let(:result) { described_class.call(shell:, profile: " ") }

    it "fails with the message" do
      expect(result.error).to eq(I18n.t("interactors.steps.profile.persist.missing"))
    end

    it "leaves printing the message to the command" do
      result
      expect(shell).not_to have_received(:say_status)
    end
  end

  context "with a profile name" do
    let(:configuration) { instance_double(Aethor::Pipeline::Pack::LocalConfiguration) }
    let(:profiles) { Aethor::Pipeline::Pack::ActiveProfile }

    before do
      allow(Aethor::Pipeline::ProductRoot).to receive(:require_pack!).and_return("/acme")
      allow(Aethor::Pipeline::Pack::Loader).to receive(:load).and_return(double(local_configuration: configuration))
      allow(profiles).to receive(:switch!).and_return("minimal")
    end

    it "selects it" do
      described_class.call(shell:, profile: "minimal")
      expect(profiles).to have_received(:switch!).with("/acme", "minimal", configuration:)
    end

    it_behaves_like "a verb that holds the workspace lock" do
      let(:act) { -> { described_class.call(shell:, profile: "minimal") } }
      let(:writer) { profiles }
      let(:write) { :switch! }
    end
  end
end
