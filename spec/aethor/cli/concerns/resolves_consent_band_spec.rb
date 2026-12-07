# frozen_string_literal: true

require "aethor/cli/concerns/resolves_consent_band"
require "aethor/adapters/host/runtime_managers/mise"

RSpec.describe Aethor::Cli::Concerns::ResolvesConsentBand do
  let(:shell) { instance_double(Thor::Shell::Basic, say: nil, say_status: nil) }
  # The terminal and the user's answer to the grouped prompt.
  let(:terminal) { { tty: true, answer: true } }
  let(:yes) { false }

  let(:prompt) do
    instance_double(TTY::Prompt, input: instance_double(IO, tty?: terminal[:tty]), yes?: terminal[:answer])
  end

  let(:host) do
    Class.new do
      include Aethor::Cli::Concerns::ResolvesConsentBand

      attr_reader :shell, :prompt

      def initialize(shell:, prompt:, yes:)
        @shell = shell
        @prompt = prompt
        @yes = yes
      end

      def resolve = resolve_grouped_consent

      def force_flag? = @yes
    end.new(shell:, prompt:, yes:)
  end

  def mise = Aethor::Host::RuntimeTrustGuidance

  before do
    allow(Aethor::Adapters::Runtime::Docker::DockerEngine)
      .to receive_messages(consent_needed?: true, non_interactive_start?: false)
    allow(Aethor::Host::TlsCaGuidance).to receive(:consent_needed?).and_return(true)
    allow(mise).to receive_messages(consent_needed?: true, untrusted_paths: ["/work/cart"], trust_paths: nil)
    allow(Aethor::Config::RuntimeManager)
      .to receive(:adapter)
      .and_return(Aethor::Adapters::Host::RuntimeManagers::Mise)
  end

  context "when the user agrees" do
    it "accepts every change" do
      expect(host.resolve).to eq(install_ca: true, start_engine: true)
    end

    it "asks once" do
      host.resolve
      expect(prompt).to have_received(:yes?).once
    end

    it "lists the changes before asking" do
      host.resolve
      expect(shell).to have_received(:say).with(/local HTTPS CA/)
    end

    it "trusts the mise configs" do
      host.resolve
      expect(mise).to have_received(:trust_paths)
    end
  end

  context "when the user declines" do
    let(:terminal) { { tty: true, answer: false } }

    it "declines every change" do
      expect(host.resolve).to eq(install_ca: false, start_engine: false)
    end

    it "prints how to trust the mise configs later" do
      host.resolve
      expect(shell).to have_received(:say_status).with(:next, %r{mise trust /work/cart}, :cyan)
    end
  end

  context "with --yes" do
    let(:yes) { true }
    let(:terminal) { { tty: false, answer: false } }

    it "accepts every change without asking" do
      expect(host.resolve).to eq(install_ca: true, start_engine: true)
    end
  end

  context "without a TTY" do
    let(:terminal) { { tty: false, answer: false } }

    it "keeps the previous defaults (no CA, engine only where the OS allows it)" do
      expect(host.resolve).to eq(install_ca: false, start_engine: false)
    end

    it "still trusts the mise configs" do
      host.resolve
      expect(mise).to have_received(:trust_paths)
    end
  end

  context "when the host needs no change" do
    before do
      allow(Aethor::Adapters::Runtime::Docker::DockerEngine).to receive(:consent_needed?).and_return(false)
      allow(Aethor::Host::TlsCaGuidance).to receive(:consent_needed?).and_return(false)
      allow(mise).to receive(:consent_needed?).and_return(false)
    end

    it "does not ask" do
      host.resolve
      expect(prompt).not_to have_received(:yes?)
    end
  end
end
