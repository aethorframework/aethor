# frozen_string_literal: true

require "aethor/adapters/host/vcs/git"

RSpec.describe Aethor::Interactors::Steps::SelfUpdate::Checkout do
  include_context "with self-update doubles"

  let(:install_kind) { instance_double(Aethor::Support::InstallKind, root:) }
  let(:git) { class_double(Aethor::Adapters::Host::Vcs::Git, available?: true, pull: true) }
  let(:runner) { class_double(Aethor::Support::ProcessRunner, call: true) }
  let(:context_extra) { { install_kind:, git:, runner: } }

  def root = "/work/aethor"

  it "fast-forwards the checkout" do
    run_step
    expect(git).to have_received(:pull).with(target_path: root)
  end

  it "runs bundle install in the checkout" do
    run_step
    expect(runner).to have_received(:call).with("bundle", "install", chdir: root)
  end

  it "suggests aethor doctor" do
    run_step
    expect(shell).to said?("Run aethor doctor to check the installation.")
  end

  context "when the pull fails" do
    before do
      allow(git).to receive(:pull).and_return(false)
    end

    it "fails" do
      expect(run_step.error).to start_with("git pull --ff-only failed")
    end

    it "does not run bundle install" do
      run_step
      expect(runner).not_to have_received(:call)
    end
  end

  context "when git is missing" do
    before do
      allow(git).to receive(:available?).and_return(false)
    end

    it "fails" do
      expect(run_step.error).to start_with("git is not available")
    end
  end

  context "with --check" do
    let(:flags) { { check: true } }

    it "does not pull" do
      run_step
      expect(git).not_to have_received(:pull)
    end
  end
end
