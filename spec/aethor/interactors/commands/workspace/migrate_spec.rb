# frozen_string_literal: true

require "aethor/interactors/commands/workspace/migrate"

RSpec.describe Aethor::Interactors::Commands::Workspace::Migrate do
  include_context "with a seeded pack"

  let(:shell) { RecordingShell.new }

  def migrate(**options)
    Aethor::Pipeline::ProductRoot.allow_temp_root do
      Aethor::Pipeline::ProductRoot.with_explicit(root) { described_class.call(shell:, options:) }
    end
  end

  context "with a host.yml that says nothing", :without_host_file do
    it "writes the host's choices" do
      migrate
      expect(Aethor::Config::HostFile.default.read).to include("runtime" => "docker", "tls" => "mkcert")
    end
  end

  context "when the pack and host.yml say everything" do
    before do
      migrate
    end

    it "says there is nothing to migrate" do
      migrate
      expect(shell.lines.last).to include("Nothing to migrate")
    end
  end

  context "with a workspace.yml without its contract" do
    before do
      make_bare_pack
      migrate
    end

    it "writes the example's sections" do
      expect(YAML.safe_load_file(File.join(pack_dir, "workspace.yml"))).to include("network", "policy", "capabilities")
    end

    it "names the file it changes" do
      expect(shell.lines).to include(a_string_including("update", "workspace.yml"))
    end
  end

  context "with the local.yml of an earlier release" do
    let(:result) { migrate }

    before do
      make_legacy_pack
    end

    it "refuses it" do
      expect(result.error).to include('local.yml is no longer read')
    end

    it "leaves it in place" do
      result
      expect(File).to exist(File.join(pack_dir, "local.yml"))
    end
  end

  context "with --dry-run" do
    before do
      make_bare_pack
      migrate(dry_run: true)
    end

    it "changes nothing" do
      expect(YAML.safe_load_file(File.join(pack_dir, "workspace.yml"))).not_to include("capabilities")
    end

    it "says so" do
      expect(shell.lines.last).to include("--dry-run")
    end
  end
end
