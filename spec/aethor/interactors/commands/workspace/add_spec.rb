# frozen_string_literal: true

require "aethor/interactors/commands/workspace/add"

RSpec.describe Aethor::Interactors::Commands::Workspace::Add do
  def append = Aethor::Interactors::Steps::Workspace::AppendRepository

  def init = Aethor::Interactors::Commands::Workspace::Init

  def scaffold = Aethor::Interactors::Steps::Apps::New

  before do
    [append, init, scaffold].each { |step| allow(step).to receive(:call!) }
  end

  context "with an existing repository" do
    before do
      described_class.call(existing: true)
    end

    it "records the repository in the workspace" do
      expect(append).to have_received(:call!)
    end

    it "then brings the workspace up with init" do
      expect(init).to have_received(:call!)
    end

    it "does not scaffold a new service" do
      expect(scaffold).not_to have_received(:call!)
    end
  end

  context "with an existing repository and the workspace in use" do
    it_behaves_like "a verb that holds the workspace lock" do
      let(:act) { -> { described_class.call(existing: true) } }
      let(:writer) { append }
      let(:write) { :call! }
    end
  end

  context "with a new service" do
    before do
      described_class.call(existing: false)
    end

    it "scaffolds the service" do
      expect(scaffold).to have_received(:call!)
    end

    it "does not record a repository" do
      expect(append).not_to have_received(:call!)
    end

    it "does not run init" do
      expect(init).not_to have_received(:call!)
    end
  end
end
