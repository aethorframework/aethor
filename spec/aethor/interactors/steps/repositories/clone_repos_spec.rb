# frozen_string_literal: true

require "aethor/interactors/steps/repositories/clone_repos"

# Uses real repository entries so every method the interactor calls on them must exist.
RSpec.describe Aethor::Interactors::Steps::Repositories::CloneRepos do
  let(:shell) { instance_double(Thor::Shell::Basic, say: nil, say_status: nil) }
  let(:installer) { Aethor::Workspace::Repositories::RepositoryInstaller }
  let(:status) { :cloned }

  # A spinner on a non-terminal output reports through the shell, whether or not the suite runs in a TTY.
  let(:result) do
    quiet = ->(message) { AethorKit::Spinner.build(message, output: TerminalOutput.new(tty: false)) }
    described_class.call(shell:, spinner_factory: quiet)
  end

  let(:entry) do
    Aethor::Config::Entries::Repository
      .new(alias: "orders", remote: "git@github.com:acme/orders-api.git", root: "/work")
  end

  before do
    allow(installer).to receive(:missing_entries).and_return([entry])
    allow(installer).to receive(:install).with(entry).and_return(status)
    allow(Aethor::Workspace::BootstrappedMarker).to receive(:clear!)
  end

  it "succeeds" do
    expect(result).to be_success
  end

  it "reports the directory the service was cloned into" do
    result
    expect(shell).to have_received(:say_status).with(anything, a_string_including("cloned into orders/"), anything)
  end

  it "marks the bootstrap as dirty" do
    expect(result.bootstrap_dirty).to be(true)
  end

  context "when the directory already exists" do
    let(:status) { :exists }

    it "warns and continues" do
      expect(result).to be_success
    end
  end

  context "when nothing is missing" do
    before do
      allow(installer).to receive(:missing_entries).and_return([])
    end

    it "says all repositories are cloned" do
      result
      expect(shell).to have_received(:say_status).with(:ok, "All repos cloned.", :green)
    end
  end
end
