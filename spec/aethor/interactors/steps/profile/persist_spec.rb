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
end
