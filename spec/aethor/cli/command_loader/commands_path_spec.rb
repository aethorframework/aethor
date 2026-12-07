# frozen_string_literal: true

require "tmpdir"

RSpec.describe Aethor::Cli::CommandLoader::CommandsPath do
  let(:reset) { CommunitySpecHelpers::ExtensionsReset.new }
  let(:directory) { Dir.mktmpdir("aethor-commands") }
  let(:builtin) { described_class::COMMANDS_PATH }

  def register_directory(path = directory)
    Aethor::Extensions.register("sample") { |extension| extension.commands_path(path) }
  end

  around do |example|
    reset.call { example.run }
  ensure
    FileUtils.remove_entry(directory)
  end

  it "lists only the built-in directory without extensions" do
    expect(described_class.roots).to eq([builtin])
  end

  it "lists extension directories after the built-in one" do
    register_directory
    expect(described_class.roots).to eq([builtin, directory])
  end

  it "skips extension directories that do not exist" do
    register_directory(File.join(directory, "missing"))
    expect(described_class.roots).to eq([builtin])
  end

  it "skips an extension directory equal to the built-in one" do
    register_directory(builtin)
    expect(described_class.roots).to eq([builtin])
  end

  it "resolves a built-in namespace to the built-in directory" do
    expect(described_class.root_for("local")).to eq(builtin)
  end

  it "resolves an extension namespace to its directory" do
    File.write(File.join(directory, "sample_ns.rb"), "")
    register_directory
    expect(described_class.root_for("sample_ns")).to eq(directory)
  end

  it "returns nil for an unknown namespace" do
    expect(described_class.root_for("unknown_ns")).to be_nil
  end
end
