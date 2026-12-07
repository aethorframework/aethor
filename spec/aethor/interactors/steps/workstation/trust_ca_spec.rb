# frozen_string_literal: true

require "stringio"
require "aethor/interactors/steps/workstation/trust_ca"

RSpec.describe Aethor::Interactors::Steps::Workstation::TrustCa do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:tty_spinner) { instance_double(TTY::Spinner, output: StringIO.new) }
  let(:result) { described_class.call(shell:, spinner_factory: ->(_message) { tty_spinner }) }
  let(:trusted) { false }
  let(:mkcert) { true }

  def provisioner = Aethor::Pipeline::Networking::TlsProvisioner

  before do
    allow(provisioner)
      .to receive_messages(ca_trusted?: trusted, tool_available?: mkcert, tool_name: "mkcert", install_ca: nil)
  end

  describe "installing the CA" do
    before do
      result
    end

    it { expect(result).to be_success }

    it "installs the CA" do
      expect(provisioner).to have_received(:install_ca)
    end

    it "reports success" do
      expect(shell)
        .to have_received(:say_status)
        .with(:ok, a_string_including(I18n.t("interactors.steps.workstation.trust_ca.installed")), :green)
    end
  end

  context "when installation raises" do
    before do
      allow(provisioner).to receive(:install_ca).and_raise(Aethor::Pipeline::Networking::NetworkingError, ["denied"])
    end

    it { expect(result).to be_failure }

    it "returns the failure message" do
      expect(result.error).to eq("denied")
    end

    it "reports the error status" do
      result
      expect(shell).to have_received(:say_status).with(:error, anything, :red)
    end
  end

  context "when the CA is already trusted" do
    let(:trusted) { true }

    before do
      result
    end

    it { expect(result).to be_success }

    it "does not install" do
      expect(provisioner).not_to have_received(:install_ca)
    end

    it "announces it" do
      expect(shell)
        .to have_received(:say_status)
        .with(:ok, I18n.t("interactors.steps.workstation.trust_ca.already_trusted"), :green)
    end
  end

  context "when mkcert is missing" do
    let(:mkcert) { false }

    it { expect(result).to be_failure }

    it "fails with the mkcert message" do
      expect(result.error).to eq(I18n.t("interactors.steps.workstation.trust_ca.tool_missing", tool: "mkcert"))
    end

    it "does not install" do
      result
      expect(provisioner).not_to have_received(:install_ca)
    end
  end
end
