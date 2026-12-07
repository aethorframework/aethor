# frozen_string_literal: true

require "aethor/interactors/steps/workspace/prepare"

RSpec.describe Aethor::Interactors::Steps::Workspace::Prepare do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:options) { {} }
  let(:pack) { false }
  let(:consent) { instance_double(Aethor::Cli::Consent, first_remote: nil) }
  let(:remotes) { [] }

  def workspace = Aethor::Interactors::Steps::Workspace

  def root = Aethor::Pipeline::ProductRoot

  def result = described_class.call(shell:, consent:, options:, remotes:)

  before do
    [workspace::Seed, workspace::DeclareRepositories, workspace::Rebind].each do |step|
      allow(step).to receive(:call!)
    end
    allow(root).to receive_messages(pack?: pack, current: "/work/product")
  end

  context "without a pack" do
    it "seeds the sample pack" do
      result
      expect(workspace::Seed).to have_received(:call!)
    end

    it "halts init" do
      expect(result).to have_attributes(halted: true)
    end

    it "says which command starts the workspace" do
      result
      expect(shell).to have_received(:say_status).with(:next, /aethor init git@github\.com:org\/repo\.git/, :cyan)
    end

    it "asks for the first remote" do
      result
      expect(consent).to have_received(:first_remote)
    end
  end

  context "without a pack and with remotes" do
    let(:remotes) { %w[git@github.com:acme/cart.git] }

    it "goes on" do
      expect(result).to be_success
    end

    it "replaces the sample services with the remotes" do
      result
      expect(workspace::DeclareRepositories)
        .to have_received(:call!)
        .with(having_attributes(remotes:, replace_sample: true))
    end

    it "asks for nothing" do
      result
      expect(consent).not_to have_received(:first_remote)
    end
  end

  context "without a pack and with a remote typed at the prompt" do
    let(:consent) { instance_double(Aethor::Cli::Consent, first_remote: "git@github.com:acme/cart.git") }

    it "goes on" do
      expect(result).to be_success
    end

    it "replaces the sample services with that remote" do
      result
      expect(workspace::DeclareRepositories)
        .to have_received(:call!)
        .with(having_attributes(remotes: %w[git@github.com:acme/cart.git], replace_sample: true))
    end
  end

  context "with a pack and remotes" do
    let(:pack) { true }
    let(:remotes) { %w[git@github.com:acme/cart.git] }

    it "appends the remotes" do
      result
      expect(workspace::DeclareRepositories).to have_received(:call!).with(having_attributes(replace_sample: false))
    end

    it "asks for nothing" do
      result
      expect(consent).not_to have_received(:first_remote)
    end
  end

  context "with a pack and --eject" do
    let(:pack) { true }
    let(:options) { { eject: true } }

    before do
      allow(root).to receive(:require_pack!).and_return("/work/product")
      allow(Aethor::Pipeline::Pack::Initializer).to receive(:eject).and_return(%w[local.yml])
    end

    it "refuses a workspace the installation is not bound to" do
      allow(root).to receive(:require_pack!)
        .and_raise(Aethor::Workspace::Binding::InstallationError, ["bound to /work/other"])
      expect(result.error).to eq("bound to /work/other")
    end

    it "writes the defaults into this product root" do
      result
      expect(Aethor::Pipeline::Pack::Initializer).to have_received(:eject).with("/work/product")
    end

    it "names each file it wrote" do
      result
      expect(shell).to have_received(:say_status).with(:create, ".aethor/local.yml", :green)
    end

    it "stops init" do
      expect(result).to have_attributes(halted: true)
    end

    it "declares nothing" do
      result
      expect(workspace::DeclareRepositories).not_to have_received(:call!)
    end

    it "says when there is nothing to write" do
      allow(Aethor::Pipeline::Pack::Initializer).to receive(:eject).and_return([])
      result
      expect(shell).to have_received(:say_status).with(:ok, /Nothing to eject/, :cyan)
    end
  end

  context "without a pack and with --eject" do
    let(:options) { { eject: true } }

    it "fails with what to run first" do
      expect(result.error).to include("Run aethor init first")
    end

    it "seeds nothing" do
      result
      expect(workspace::Seed).not_to have_received(:call!)
    end
  end

  context "with a pack and --rebind" do
    let(:pack) { true }
    let(:options) { { rebind: true } }

    it "moves the binding to this product root" do
      result
      expect(workspace::Rebind).to have_received(:call!).with(having_attributes(target: "/work/product"))
    end

    it "declares nothing" do
      result
      expect(workspace::DeclareRepositories).not_to have_received(:call!)
    end
  end
end
