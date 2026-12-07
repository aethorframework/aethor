# frozen_string_literal: true

require "aethor/cli/consent"

RSpec.describe Aethor::Cli::Concerns::ResolvesRepairs do
  subject(:answer) { consent.apply_repairs }

  let(:tty) { true }
  let(:yes) { true }
  let(:options) { {} }

  let(:consent) do
    prompt = instance_double(TTY::Prompt, input: instance_double(IO, tty?: tty), yes?: yes)
    Aethor::Cli::Consent.new(shell: instance_double(Thor::Shell::Basic), prompt:, options:)
  end

  it "accepts when the user says yes" do
    expect(answer).to eq(:accepted)
  end

  context "when the user says no" do
    let(:yes) { false }

    it { is_expected.to eq(:declined) }
  end

  context "without a terminal" do
    let(:tty) { false }

    it "is unattended without --yes" do
      expect(answer).to eq(:unattended)
    end

    context "with --yes" do
      let(:options) { { yes: true } }

      it { is_expected.to eq(:accepted) }
    end
  end
end
