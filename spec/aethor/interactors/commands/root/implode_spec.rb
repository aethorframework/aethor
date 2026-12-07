# frozen_string_literal: true

require "aethor/interactors/commands/root/implode"

RSpec.describe Aethor::Interactors::Commands::Root::Implode do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil, say: nil) }

  let(:hint) do
    instance_double(Aethor::Interactors::Steps::SelfUpdate::UninstallHint, command: "gem uninstall aethor")
  end

  def purge = Aethor::Interactors::Steps::Stack::SoftPurge

  def artifacts = Aethor::Interactors::Steps::Workspace::RemoveArtifacts

  before do
    allow(Aethor::Interactors::Steps::SelfUpdate::UninstallHint).to receive(:new).and_return(hint)
    [purge, artifacts].each { |step| allow(step).to receive(:call!) }
  end

  describe "teardown" do
    before do
      described_class.call(shell:)
    end

    it "soft-purges the stack with volumes and the build cache" do
      expect(purge)
        .to have_received(:call!)
        .with(having_attributes(remove_volumes: true, prune_build_cache: true, include_local_compose: false))
    end

    it "removes the per-user artifacts" do
      expect(artifacts).to have_received(:call!)
    end

    it "prints the uninstall command" do
      expect(shell).to have_received(:say_status).with(:next, include("gem uninstall aethor"), :cyan)
    end
  end

  context "when aethor is not a RubyGems install" do
    before do
      allow(hint).to receive(:command).and_return(nil)
      described_class.call(shell:)
    end

    it "prints the generic uninstall note" do
      expect(shell)
        .to have_received(:say_status)
        .with(:next, I18n.t("interactors.commands.root.implode.uninstall_other"), :cyan)
    end
  end

  context "when the purge fails" do
    before do
      allow(purge).to receive(:call!) { |context| context.fail!(error: "purge failed") }
    end

    it "fails with the purge error" do
      expect(described_class.call(shell:).error).to eq("purge failed")
    end

    it "does not remove the artifacts" do
      described_class.call(shell:)
      expect(artifacts).not_to have_received(:call!)
    end
  end
end
