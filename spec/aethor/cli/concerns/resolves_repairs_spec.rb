# frozen_string_literal: true

require "aethor/cli/consent"

RSpec.describe Aethor::Cli::Concerns::ResolvesRepairs do
  let(:tty) { true }
  let(:yes) { true }
  let(:options) { {} }
  let(:prompt) { instance_double(TTY::Prompt, input: instance_double(IO, tty?: tty), yes?: yes) }

  let(:consent) do
    Aethor::Cli::Consent.new(shell: instance_double(Thor::Shell::Basic), prompt:, options:)
  end

  describe "#apply_repairs" do
    subject(:answer) { consent.apply_repairs }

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
    end

    context "without a terminal, with --yes" do
      let(:tty) { false }
      let(:options) { { yes: true } }

      it { is_expected.to eq(:accepted) }
    end
  end

  describe "#remove_leftovers" do
    subject(:answer) { consent.remove_leftovers }

    it "accepts when the user says yes" do
      expect(answer).to eq(:accepted)
    end

    it "takes no for Enter" do
      answer
      expect(prompt).to have_received(:yes?).with(a_string_including("Their data is lost"), default: false)
    end

    context "when the user says no" do
      let(:yes) { false }

      it { is_expected.to eq(:declined) }
    end

    context "when the user interrupts the question" do
      before do
        allow(prompt).to receive(:yes?).and_raise(TTY::Reader::InputInterrupt)
      end

      it { is_expected.to eq(:declined) }
    end

    context "without a terminal" do
      let(:tty) { false }

      it "is unattended without --yes" do
        expect(answer).to eq(:unattended)
      end
    end

    context "without a terminal, with --yes" do
      let(:tty) { false }
      let(:options) { { yes: true } }

      it { is_expected.to eq(:accepted) }
    end
  end
end
