# frozen_string_literal: true

require "aethor/interactors/steps/workspace/write_defaults"

RSpec.describe Aethor::Interactors::Steps::Workspace::WriteDefaults do
  include_context "with a seeded pack"

  let(:shell) { RecordingShell.new }

  def write_defaults
    Aethor::Pipeline::ProductRoot.allow_temp_root do
      Aethor::Pipeline::ProductRoot.with_explicit(root) { described_class.call(shell:) }
    end
  end

  context "with a workspace.yml that leaves its contract to aethor's defaults" do
    before do
      make_legacy_pack
      FileUtils.rm(File.join(pack_dir, "local.yml"))
      write_defaults
    end

    it "writes the contract into workspace.yml" do
      expect(YAML.safe_load_file(File.join(pack_dir, "workspace.yml"))).to include("capabilities")
    end

    it "notes the default domain" do
      expect(shell.lines).to include(a_string_including("network.domain is sample.localhost"))
    end
  end

  context "with a pack that still has local.yml" do
    before do
      make_legacy_pack
      write_defaults
    end

    it "leaves it to aethor migrate" do
      expect(File).to exist(File.join(pack_dir, "local.yml"))
    end
  end
end
