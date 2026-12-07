# frozen_string_literal: true

require "fileutils"
require "tmpdir"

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
