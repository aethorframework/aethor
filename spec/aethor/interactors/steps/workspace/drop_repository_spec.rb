# frozen_string_literal: true

require "aethor/interactors/steps/workspace/drop_repository"

RSpec.describe Aethor::Interactors::Steps::Workspace::DropRepository do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:remover) { instance_double(Aethor::Workspace::Apps::Contract::Standardize::WorkspaceRemove, write: outcome) }
  let(:status) { :changed }
  let(:outcome) { Aethor::Workspace::Apps::Contract::Standardize::WorkspaceRemove::Result.new(status:, body: "") }
  let(:result) { described_class.call(shell:, service: "pay") }

  before do
    allow(Aethor::Pipeline::Pack::Workspace::Schema).to receive(:config_path).and_return("/work/.aethor/workspace.yml")
    allow(Aethor::Workspace::Apps::Contract::Standardize::WorkspaceRemove).to receive(:new).and_return(remover)
  end

  it "removes the service from workspace.yml" do
    result
    expect(Aethor::Workspace::Apps::Contract::Standardize::WorkspaceRemove)
      .to have_received(:new)
      .with(path: "/work/.aethor/workspace.yml", app_alias: "pay")
  end

  it "says so" do
    result
    expect(shell).to have_received(:say_status).with(:ok, "Removed pay from .aethor/workspace.yml", :green)
  end

  context "when the service is not listed" do
    let(:status) { :unknown_alias }

    it "fails with the error already shown" do
      expect(result).to have_attributes(failure?: true, reported: true)
    end

    it "says which service" do
      result
      expect(shell)
        .to have_received(:say_status)
        .with(:error, "pay is not listed under services: in .aethor/workspace.yml.", :red)
    end
  end
end
