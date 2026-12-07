# frozen_string_literal: true

require "aethor/interactors/steps/repositories/delete_clone"

RSpec.describe Aethor::Interactors::Steps::Repositories::DeleteClone do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:clone) { instance_double(Aethor::Config::Entries::Repository, present?: present, directory_name: "pay") }
  let(:present) { true }
  let(:options) { {} }
  let(:result) { described_class.call(shell:, options:, service: "pay", clone:) }

  def installer = Aethor::Workspace::Repositories::RepositoryInstaller

  before do
    allow(installer).to receive(:remove).and_return(:removed)
  end

  context "without --delete" do
    it "keeps the clone" do
      result
      expect(installer).not_to have_received(:remove)
    end

    it "says where the clone stays" do
      result
      expect(shell).to have_received(:say_status).with(:ok, /pay clone kept in pay\/ .*--delete/, :green)
    end
  end

  context "with --delete" do
    let(:options) { { delete: true } }

    it "deletes the clone" do
      result
      expect(installer).to have_received(:remove).with(clone)
    end

    it "says so" do
      result
      expect(shell).to have_received(:say_status).with(:ok, "pay clone deleted (pay/)", :green)
    end

    it "warns when the clone could not be deleted" do
      allow(installer).to receive(:remove).and_return(:failed)
      result
      expect(shell).to have_received(:say_status).with(:warn, /Could not delete pay\//, :yellow)
    end
  end

  context "when the service has no clone" do
    let(:present) { false }
    let(:options) { { delete: true } }

    it "says nothing" do
      result
      expect(shell).not_to have_received(:say_status)
    end
  end
end
