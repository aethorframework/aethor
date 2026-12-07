# frozen_string_literal: true

require "aethor/cli/consent"

RSpec.describe Aethor::Cli::Concerns::ResolvesServices do
  let(:tty) { true }
  let(:options) { {} }
  let(:prompt) { instance_double(TTY::Prompt, input: instance_double(IO, tty?: tty), ask: "", yes?: false) }
  let(:consent) { Aethor::Cli::Consent.new(shell: instance_double(Thor::Shell::Basic), prompt:, options:) }

  describe "#first_remote" do
    it "asks for it and returns what was typed, without spaces around" do
      allow(prompt).to receive(:ask).and_return(" git@github.com:acme/cart.git ")
      expect(consent.first_remote).to eq("git@github.com:acme/cart.git")
    end

    it "is nil when the answer is blank" do
      expect(consent.first_remote).to be_nil
    end

    it "is nil when the person interrupts" do
      allow(prompt).to receive(:ask).and_raise(TTY::Reader::InputInterrupt)
      expect(consent.first_remote).to be_nil
    end

    context "without a terminal" do
      let(:tty) { false }

      it "is nil and asks nothing" do
        consent.first_remote
        expect(prompt).not_to have_received(:ask)
      end
    end
  end

  describe "#delete_clone?" do
    it "is no when the person says no" do
      expect(consent.delete_clone?("pay")).to be(false)
    end

    it "is yes when the person says yes" do
      allow(prompt).to receive(:yes?).and_return(true)
      expect(consent.delete_clone?("pay")).to be(true)
    end

    it "asks with no as the default" do
      consent.delete_clone?("pay")
      expect(prompt).to have_received(:yes?).with(/Delete the clone of pay\?/, default: false)
    end

    it "is no when the person interrupts" do
      allow(prompt).to receive(:yes?).and_raise(TTY::Reader::InputInterrupt)
      expect(consent.delete_clone?("pay")).to be(false)
    end

    context "with --yes" do
      let(:options) { { yes: true } }

      it "is yes without asking" do
        consent.delete_clone?("pay")
        expect(prompt).not_to have_received(:yes?)
      end
    end

    context "without a terminal and without --yes" do
      let(:tty) { false }

      it "is no" do
        expect(consent.delete_clone?("pay")).to be(false)
      end
    end
  end

  describe "#fresh_clones" do
    it "is declined when the person says no" do
      expect(consent.fresh_clones).to eq(:declined)
    end

    it "is accepted when the person says yes" do
      allow(prompt).to receive(:yes?).and_return(true)
      expect(consent.fresh_clones).to eq(:accepted)
    end

    it "asks with no as the default" do
      consent.fresh_clones
      expect(prompt).to have_received(:yes?).with(/Delete every clone/, default: false)
    end

    it "is declined when the person interrupts" do
      allow(prompt).to receive(:yes?).and_raise(TTY::Reader::InputInterrupt)
      expect(consent.fresh_clones).to eq(:declined)
    end

    context "with --yes" do
      let(:options) { { yes: true } }

      it "is accepted without asking" do
        consent.fresh_clones
        expect(prompt).not_to have_received(:yes?)
      end
    end

    context "without a terminal and without --yes" do
      let(:tty) { false }

      it "is unattended" do
        expect(consent.fresh_clones).to eq(:unattended)
      end
    end
  end
end
