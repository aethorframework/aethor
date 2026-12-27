# frozen_string_literal: true

require "fileutils"

RSpec.describe Aethor::Cli::Commands::Workspace::Add do
  let(:target) do
    Aethor::Workspace::Apps::AppNewTarget::Target.new(
      app_alias: "billing",
      remote: "git@github.com:acme/billing.git",
      dest: "/work/billing",
    )
  end

  def add = Aethor::Interactors::Commands::Workspace::Add

  before do
    allow(add).to receive(:call).and_return(Interactor::Context.new)
    allow(Aethor::Workspace::Apps::AppResolver).to receive(:known?).and_return(false)
    allow(Aethor::Workspace::Apps::AppNewTarget).to receive(:resolve).and_return([:ok, target])
  end

  context "with a remote" do
    before do
      described_class.start(%w[add git@github.com:acme/orders.git])
    end

    it "adds the existing repository under its name" do
      expect(add)
        .to have_received(:call)
        .with(hash_including(app_alias: "orders", remote: "git@github.com:acme/orders.git", existing: true))
    end
  end

  context "with a name" do
    before do
      described_class.start(%w[add billing])
    end

    it "scaffolds a new service at the resolved target" do
      expect(add).to have_received(:call).with(hash_including(app_alias: "billing", dest: "/work/billing"))
    end

    it "does not mark it as an existing repository" do
      expect(add).not_to have_received(:call).with(hash_including(existing: true))
    end
  end

  context "with --dry-run" do
    # @return [String] what the command printed
    def dry_run
      original = $stdout
      $stdout = StringIO.new
      described_class.start(%w[add billing --dry-run])
      $stdout.string
    ensure
      $stdout = original
    end

    it "prints the target" do
      expect(dry_run).to include("/work/billing")
    end

    it "adds nothing" do
      dry_run
      expect(add).not_to have_received(:call)
    end
  end

  context "with a remote whose name is already listed" do
    before do
      allow(Aethor::Workspace::Apps::AppResolver).to receive(:known?).with("orders").and_return(true)
    end

    it "refuses it" do
      expect { described_class.start(%w[add git@github.com:acme/orders.git]) }
        .to raise_error(SystemExit).and output(/already listed/).to_stderr
    end
  end

  describe ".default_project_name" do
    let(:sandbox) { CommunitySpecHelpers::RootSandbox.new("app-new-default-name-specs") }
    let(:active_name) { "primary" }

    before do
      Aethor::Pipeline::Pack::Initializer.call(sandbox.root("primary"))
    end

    around do |example|
      sandbox.call { sandbox.activate(active_name, &example) }
    end

    context "when installation binding refuses a mismatched ProductRoot" do
      let(:active_name) { "secondary" }

      before do
        FileUtils.cp_r(File.join(sandbox.root("primary"), ".aethor"), File.join(sandbox.root("secondary"), ".aethor"))
      end

      it "falls back to the generic name" do
        expect(described_class.default_project_name).to eq("workspace")
      end
    end

    context "when the ProductRoot is bound" do
      it "returns the workspace metadata name, its directory's" do
        expect(described_class.default_project_name).to eq("primary")
      end
    end
  end
end
