# frozen_string_literal: true

require "aethor/interactors/steps/workstation/bootstrap/consent"

RSpec.describe Aethor::Interactors::Steps::Workstation::Bootstrap::Consent do
  let(:consent) { instance_double(Aethor::Cli::Consent, **answers) }
  let(:bootstrapped) { false }
  let(:incomplete) { [] }
  let(:result) { described_class.call(consent:) }

  let(:answers) do
    {
      host_changes: { install_ca: true, start_engine: true },
      docker_socket_ready?: true,
      interactive?: true,
      continue_without?: true,
    }
  end

  before do
    allow(Aethor::Workspace::BootstrappedMarker).to receive(:marked?).and_return(bootstrapped)
    allow(Aethor::Workspace::Apps::Contract::Contract)
      .to receive(:audit)
      .and_return(instance_double(Aethor::Workspace::Apps::Contract::Contract::Report, incomplete_repos: incomplete))
  end

  it "passes the answers for the host changes on to Bringup" do
    expect(result).to have_attributes(install_ca: true, start_engine: true)
  end

  context "when init already ran once" do
    let(:bootstrapped) { true }

    it "does not ask for the host changes again" do
      expect(result).to have_attributes(install_ca: false, start_engine: false)
    end
  end

  context "when the Docker socket is not usable yet" do
    let(:answers) { super().merge(docker_socket_ready?: false) }

    it "halts init" do
      expect(result).to have_attributes(halted: true)
    end
  end

  context "when the user declines an incomplete repository" do
    let(:incomplete) { [:cart] }
    let(:answers) { super().merge(continue_without?: false) }

    it "halts init" do
      expect(result).to have_attributes(halted: true)
    end
  end

  context "with incomplete repositories and no terminal" do
    let(:incomplete) { [:cart] }
    let(:answers) { super().merge(interactive?: false) }

    it "goes on without asking" do
      expect(result).to be_success
    end
  end
end
