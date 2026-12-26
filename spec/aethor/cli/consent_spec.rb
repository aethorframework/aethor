# frozen_string_literal: true

require "aethor/cli/consent"

RSpec.describe Aethor::Cli::Consent do
  subject(:consent) { described_class.new(shell:, prompt:, options:) }

  let(:shell) { instance_double(Thor::Shell::Basic, say: nil, say_status: nil) }
  let(:options) { {} }
  let(:terminal) { { tty: true, answer: true } }
  let(:choice_set) { Aethor::Interactors::Steps::Profile::Select::ChoiceSet }

  let(:prompt) do
    instance_double(
      TTY::Prompt,
      input: instance_double(IO, tty?: terminal[:tty]),
      yes?: terminal[:answer],
      select: "minimal",
    )
  end

  def repo(name)
    instance_double(
      Aethor::Workspace::Apps::Contract::Contract::RepoResult,
      repo_alias: name,
      missing_labels: "Dockerfile",
    )
  end

  def choices(names)
    choice_set.new(names:, default: "default")
  end

  describe "#interactive?" do
    let(:terminal) { { tty: false, answer: true } }

    it "is false without a terminal" do
      expect(consent.interactive?).to be(false)
    end
  end

  describe "#continue_without?" do
    it "continues when the user accepts every incomplete repository" do
      expect(consent.continue_without?([repo("cart"), repo("orders")])).to be(true)
    end

    context "when the user declines one" do
      let(:terminal) { { tty: true, answer: false } }

      it "stops" do
        expect(consent.continue_without?([repo("cart")])).to be(false)
      end

      it "says init was cancelled" do
        consent.continue_without?([repo("cart")])
        expect(shell).to have_received(:say_status).with(:warn, "Init cancelled.", :yellow)
      end
    end

    context "with --yes" do
      let(:options) { { yes: true } }

      it "continues without asking" do
        consent.continue_without?([repo("cart")])
        expect(prompt).not_to have_received(:yes?)
      end
    end
  end

  describe "#profile" do
    it "takes the default profile without asking" do
      expect(consent.profile(choices(%w[default minimal]))).to eq("default")
    end

    it "asks nothing when the pack has a default profile" do
      consent.profile(choices(%w[default minimal]))
      expect(prompt).not_to have_received(:select)
    end

    it "takes the only profile when there is no default" do
      expect(consent.profile(choices(%w[minimal]))).to eq("minimal")
    end

    it "takes the profile the user picks when there is no default" do
      expect(consent.profile(choices(%w[full minimal]))).to eq("minimal")
    end

    context "without a terminal" do
      let(:terminal) { { tty: false, answer: true } }

      it "refuses to choose" do
        expect { consent.profile(choices(%w[full minimal])) }
          .to raise_error(Thor::Error, /Interactive terminal/)
      end
    end

    context "when the user presses Ctrl-C" do
      before do
        allow(prompt).to receive(:select).and_raise(TTY::Reader::InputInterrupt)
      end

      it "returns no profile" do
        expect(consent.profile(choices(%w[full minimal]))).to eq("")
      end
    end
  end

  describe "the questions the concerns answer" do
    before do
      allow(Aethor::Host::TlsCaGuidance).to receive(:consent_needed?).and_return(true)
      allow(Aethor::Adapters::Runtime::Docker::DockerEngine).to receive(:consent_needed?).and_return(false)
    end

    it "asks to install the CA when it is needed" do
      expect(consent.install_ca?).to be(true)
    end

    it "does not start the engine when nothing needs it" do
      expect(consent.start_engine?).to be(false)
    end
  end

  describe "#package_manager_ready?" do
    let(:terminal) { { tty: false, answer: true } }

    before do
      allow(Aethor::Config::InstallState).to receive(:package_manager_configured?).and_return(false)
      allow(Aethor::Config::InstallState).to receive(:write_package_manager!)
      allow(Aethor::Support::HostOs).to receive(:os_key).and_return(:macos)
      allow(Aethor::Config::PackageManager).to receive_messages(choices: %w[homebrew], suggestion: "homebrew")
    end

    it "takes the suggested package manager without saying so" do
      consent.package_manager_ready?
      expect(shell).not_to have_received(:say)
    end

    it "names the host OS and the package manager with -v" do
      Aethor::Support::Verbosity.with(true) { consent.package_manager_ready? }
      expect(shell).to have_received(:say).with("Detected host OS: macos")
    end
  end
end
