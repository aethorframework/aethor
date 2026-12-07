# frozen_string_literal: true

require "aethor/interactors/steps/repositories/confirm_fresh"

RSpec.describe Aethor::Interactors::Steps::Repositories::ConfirmFresh do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:answer) { :accepted }
  let(:consent) { instance_double(Aethor::Cli::Consent, fresh_clones: answer) }

  def result = described_class.call(shell:, consent:)

  it "goes on when the person accepts" do
    expect(result).to be_success
  end

  context "when the person declines" do
    let(:answer) { :declined }

    it "halts the verb" do
      expect(result).to have_attributes(halted: true)
    end

    it "says nothing was deleted" do
      result
      expect(shell).to have_received(:say_status).with(:warn, "Nothing deleted.", :yellow)
    end
  end

  context "without a terminal and without --yes" do
    let(:answer) { :unattended }

    it "fails" do
      expect(result).to be_failure
    end

    it "says how to run it" do
      expect(result.error).to include("run it on a terminal, or pass --yes")
    end
  end
end
