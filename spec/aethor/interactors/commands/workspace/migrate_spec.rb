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

  context "without local.yml, and a host.yml that says nothing" do
    it "writes the host's choices aethor took from its defaults" do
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

  context "with the local.yml of an earlier release" do
    before do
      make_legacy_pack
    end

    it "removes local.yml" do
      migrate
      expect(File).not_to exist(File.join(pack_dir, "local.yml"))
    end

    it "writes the other profiles as variants" do
      migrate
      expect(File).to exist(File.join(pack_dir, "profiles", "minimal.yml"))
    end

    it "names each file it changes" do
      migrate
      expect(shell.lines)
        .to include(a_string_including("remove", "local.yml"), a_string_including("create", "minimal.yml"))
    end
  end

  context "with --dry-run" do
    before do
      make_legacy_pack
      migrate(dry_run: true)
    end

    it "changes nothing" do
      expect(File).to exist(File.join(pack_dir, "local.yml"))
    end

    it "says so" do
      expect(shell.lines.last).to include("--dry-run")
    end
  end
end
