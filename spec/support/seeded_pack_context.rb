# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require "yaml"

# A temporary product root holding a copy of the example pack, plus helpers to add
# configuration files and one fake extension kind.
RSpec.shared_context "with a seeded pack" do
  let(:root) { Dir.mktmpdir("aethor-pack-spec") }
  let(:extensions_reset) { CommunitySpecHelpers::ExtensionsReset.new }
  let(:pack_dir) { Aethor::Pipeline::Pack::Paths.pack_dir(root) }

  let(:register_fake_kind) do
    lambda do |**overrides|
      attributes = FakeConfigurationKind.attributes(**overrides)
      Aethor::Extensions.register("fake") { |extension| extension.configuration_kind(**attributes) }
    end
  end

  # Turns the pack into one of an earlier release: workspace.yml without its contract, and local.yml.
  def make_legacy_pack
    workspace = File.join(pack_dir, "workspace.yml")
    File.write(workspace, YAML.dump(YAML.safe_load_file(workspace).except("network", "policy", "capabilities")))
    FileUtils.rm_rf(File.join(pack_dir, "profiles"))
    FileUtils.cp(File.join(REPO_ROOT, "spec", "fixtures", "legacy_pack", "local.yml"), pack_dir)
  end

  # Puts the example pack back (workspace.yml with its contract, the variants) and removes local.yml.
  def restore_example_pack
    example = Aethor::Pipeline::Pack::Initializer.example_root
    FileUtils.cp(File.join(example, "workspace.yml"), pack_dir)
    FileUtils.cp_r(File.join(example, "profiles"), pack_dir)
    FileUtils.rm_f(File.join(pack_dir, "local.yml"))
  end

  def write_configuration(relative, content = "name: sample\n")
    path = File.join(pack_dir, relative)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, content)
  end

  before do
    FileUtils.cp_r(Aethor::Pipeline::Pack::Initializer.example_root, Aethor::Pipeline::Pack::Paths.pack_dir(root))
  end

  around do |example|
    extensions_reset.call { example.run }
  ensure
    FileUtils.remove_entry(root)
  end
end
