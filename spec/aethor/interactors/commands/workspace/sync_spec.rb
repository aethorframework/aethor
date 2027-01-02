# frozen_string_literal: true

require "aethor/interactors/commands/workspace/sync"

RSpec.describe Aethor::Interactors::Commands::Workspace::Sync do
  let(:options) { {} }

  def repositories = Aethor::Interactors::Steps::Repositories

  def result = described_class.call(options:)

  before do
    (described_class::PULL + described_class::FRESH).uniq.each { |step| allow(step).to receive(:call!) }
  end

  it "pulls the clones, initializes the projects, then links the skills" do
    expect(described_class::PULL)
      .to eq([repositories::SyncRepos, repositories::InitializeProjects, repositories::LinkSkills])
  end

  it "runs the pull steps by default" do
    result
    expect(repositories::SyncRepos).to have_received(:call!)
  end

  it "deletes no clone by default" do
    result
    expect(repositories::RemoveRepos).not_to have_received(:call!)
  end

  context "with --fresh" do
    let(:options) { { fresh: true } }

    def fresh_steps
      [
        repositories::ConfirmFresh,
        Aethor::Interactors::Steps::Stack::SoftPurge,
        repositories::RemoveRepos,
        repositories::Setup,
        repositories::LinkSkills,
      ]
    end

    it "asks, purges the stack, deletes the clones, clones and initializes them, then links the skills" do
      expect(described_class::FRESH).to eq(fresh_steps)
    end

    it "deletes the clones" do
      result
      expect(repositories::RemoveRepos).to have_received(:call!)
    end

    it "does not pull" do
      result
      expect(repositories::SyncRepos).not_to have_received(:call!)
    end

    it "prunes the build history" do
      expect(result.prune_build_history).to be(true)
    end

    it "stops when the question is declined" do
      allow(repositories::ConfirmFresh).to receive(:call!) { |context| context.fail!(halted: true) }
      result
      expect(repositories::RemoveRepos).not_to have_received(:call!)
    end

    context "when another verb holds the workspace lock" do
      include_context "with a workspace without services"

      before do
        allow(Aethor::Pipeline::ProductRoot).to receive(:pack?).and_return(true)
        holder = Aethor::Pipeline::Runtime::WorkspaceLock::Holder.new(
          pid: 4242,
          command: "aethor up",
          since: nil,
          mode: nil,
        )
        allow(Aethor::Pipeline::Runtime::WorkspaceLock)
          .to receive(:hold)
          .and_raise(Aethor::Pipeline::Runtime::WorkspaceLock::Held.new(holder))
        result
      end

      it "has asked its question already" do
        expect(repositories::ConfirmFresh).to have_received(:call!)
      end

      it "purges nothing" do
        expect(Aethor::Interactors::Steps::Stack::SoftPurge).not_to have_received(:call!)
      end
    end

    it_behaves_like "a verb that holds the workspace lock" do
      let(:act) { -> { result } }
      let(:writer) { repositories::RemoveRepos }
      let(:write) { :call! }
    end
  end

  it_behaves_like "a verb that holds the workspace lock" do
    let(:act) { -> { result } }
    let(:writer) { repositories::SyncRepos }
    let(:write) { :call! }
  end

  context "with the clones of the workspace" do
    it_behaves_like "a verb that takes the lock", level: :checkout, name: "cart", mode: :exclusive do
      let(:act) { -> { result } }
      let(:declared_services) { %w[cart] }
    end

    it_behaves_like "a verb that takes the lock", level: :definition, mode: :shared do
      let(:act) { -> { result } }
    end
  end
end
