# frozen_string_literal: true

require "aethor/interactors/steps/workspace/plan_removal"

RSpec.describe Aethor::Interactors::Steps::Workspace::PlanRemoval do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:consent) { instance_double(Aethor::Cli::Consent, delete_clone?: true) }
  let(:options) { {} }
  let(:present) { true }

  let(:services) do
    %w[cart pay].map do |name|
      source = instance_double(
        Aethor::Pipeline::Pack::Workspace::Document::RepositorySource,
        remote: "git@github.com:acme/#{name}.git",
        branch: "main",
      )
      instance_double(Aethor::Pipeline::Pack::Workspace::Document::Service, name:, repository: source)
    end
  end

  def result(name: "pay") = described_class.call(shell:, consent:, options:, name:)

  before do
    allow(Aethor::Pipeline::Pack::Workspace::Parser).to receive(:load)
      .and_return(instance_double(Aethor::Pipeline::Pack::Workspace::Document, services:))
    allow(Aethor::Pipeline::ProductRoot).to receive(:current).and_return("/work/product")
    allow(Dir).to receive(:exist?).and_call_original
    allow(Dir).to receive(:exist?).with("/work/product/pay").and_return(present)
  end

  it "sets the service" do
    expect(result.service).to eq("pay")
  end

  it "sets the repository of its clone" do
    expect(result.clone).to have_attributes(directory_name: "pay", absolute_path: "/work/product/pay")
  end

  it "asks nothing without --delete" do
    result
    expect(consent).not_to have_received(:delete_clone?)
  end

  context "with a name that is not a service" do
    it "fails" do
      expect(result(name: "nope")).to be_failure
    end

    it "lists the services there are" do
      expect(result(name: "nope").error).to eq("nope is not a service of .aethor/workspace.yml (cart, pay).")
    end
  end

  context "with --delete" do
    let(:options) { { delete: true } }

    it "asks about the clone of the service" do
      result
      expect(consent).to have_received(:delete_clone?).with("pay")
    end

    it "goes on after a yes" do
      expect(result).to be_success
    end

    context "when the person declines" do
      let(:consent) { instance_double(Aethor::Cli::Consent, delete_clone?: false) }

      it "halts the verb" do
        expect(result).to have_attributes(halted: true)
      end

      it "says nothing was removed" do
        result
        expect(shell).to have_received(:say_status).with(:warn, "Nothing removed.", :yellow)
      end
    end

    context "when the service has no clone" do
      let(:present) { false }

      it "asks nothing" do
        result
        expect(consent).not_to have_received(:delete_clone?)
      end
    end
  end
end
