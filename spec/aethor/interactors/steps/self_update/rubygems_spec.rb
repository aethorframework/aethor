# frozen_string_literal: true

RSpec.describe Aethor::Interactors::Steps::SelfUpdate::Rubygems do
  include_context "with self-update doubles"

  let(:context_extra) { { gem_update: } }

  let(:update_result) do
    Aethor::Interactors::Steps::SelfUpdate::GemUpdate::Result.new(status: :updated, output: "gem output")
  end

  let(:gem_update) do
    instance_double(
      Aethor::Interactors::Steps::SelfUpdate::GemUpdate,
      call: update_result,
      managed_ruby?: false,
      reshim: true,
    )
  end

  let(:rows) do
    [
      SelfUpdateRows.build("sample-a", "1.0.0", "1.1.0"),
      SelfUpdateRows.build("aethor", "0.1.0", "0.2.0"),
    ]
  end

  before do
    allow(Aethor::Interactors::Steps::SelfUpdate::PackageVersions::InstalledVersions)
      .to receive(:newest).and_return(Gem::Version.new("0.2.0"))
  end

  it "reports each outdated package" do
    run_step
    expect(shell).to said?("aethor 0.1.0 -> 0.2.0")
  end

  it "updates the outdated packages in order" do
    run_step
    expect(gem_update).to have_received(:call).with(%w[sample-a aethor])
  end

  it "reports the new version" do
    run_step
    expect(shell).to said?("aethor is now 0.2.0")
  end

  it "suggests aethor doctor" do
    run_step
    expect(shell).to said?("Run aethor doctor to check the installation.")
  end

  it "does not print the gem output by default" do
    run_step
    expect(shell).not_to have_received(:say)
  end

  context "when verbose" do
    let(:flags) { { verbose: true } }

    it "prints the gem output" do
      run_step
      expect(shell).to have_received(:say).with("gem output")
    end
  end

  context "with --check and an update available" do
    let(:flags) { { check: true } }

    it "fails so scripts see exit 1" do
      expect(run_step).to be_failure
    end

    it "does not update" do
      run_step
      expect(gem_update).not_to have_received(:call)
    end
  end

  context "when everything is current" do
    let(:flags) { { check: true } }
    let(:rows) { [SelfUpdateRows.build("aethor", "0.2.0", "0.2.0")] }

    it "succeeds" do
      expect(run_step).to be_success
    end

    it "says so" do
      run_step
      expect(shell).to said?("aethor 0.2.0 is up to date")
    end
  end

  context "when the gem server has no release of the package" do
    let(:flags) { { check: true } }
    let(:rows) { [SelfUpdateRows.build("aethor", "0.1.0", nil)] }

    it "succeeds because there is nothing to install" do
      expect(run_step).to be_success
    end

    it "says the package has no published release" do
      run_step
      expect(shell).to said?("aethor 0.1.0: no release published on the gem server")
    end

    it "does not call it up to date" do
      run_step
      expect(shell).not_to said?(/up to date/)
    end

    it "ends with nothing to update" do
      run_step
      expect(shell).to said?("Nothing to update.")
    end
  end

  context "when the gem server cannot be reached" do
    before do
      allow(package_versions).to receive(:rows).and_raise(Aethor::Support::GemServer::Unavailable)
    end

    it "fails with the neutral message" do
      expect(run_step.error).to eq("could not reach the gem server; check your connection and try again")
    end
  end

  context "when the gem directory is not writable" do
    let(:update_result) do
      Aethor::Interactors::Steps::SelfUpdate::GemUpdate::Result.new(status: :permission_denied, output: "")
    end

    it "suggests a Ruby under the home directory" do
      expect(run_step.error).to include("Use a Ruby installed under your home directory")
    end

    it "never suggests sudo" do
      expect(run_step.error).not_to include("sudo")
    end
  end

  context "when gem update fails otherwise" do
    let(:update_result) { Aethor::Interactors::Steps::SelfUpdate::GemUpdate::Result.new(status: :failed, output: "") }

    it "points to verbose output" do
      expect(run_step.error).to include("aethor self-update -v")
    end
  end

  context "when the running Ruby is managed by mise" do
    before do
      allow(gem_update)
        .to receive_messages(managed_ruby?: true, ruby_manager: Aethor::Adapters::Host::RuntimeManagers::Mise)
    end

    it "runs mise reshim" do
      run_step
      expect(gem_update).to have_received(:reshim)
    end

    it "warns without failing when reshim fails" do
      allow(gem_update).to receive(:reshim).and_return(false)
      run_step
      expect(shell).to said?(/mise reshim failed/)
    end

    it "still succeeds when reshim fails" do
      allow(gem_update).to receive(:reshim).and_return(false)
      expect(run_step).to be_success
    end
  end
end
