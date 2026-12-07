# frozen_string_literal: true

RSpec.describe Aethor::Cli::CommandLoader::Discovery do
  subject(:entries) { described_class.new.call }

  let(:reset) { CommunitySpecHelpers::ExtensionsReset.new }
  let(:directory) { File.expand_path("../../../fixtures/extension_commands", __dir__) }
  let(:namespace_class) { Aethor::Cli::Commands::ExtensionFixture }

  around do |example|
    reset.call do
      Aethor::Extensions.register("sample") { |extension| extension.commands_path(directory) }
      example.run
    end
  end

  it "discovers a namespace from an extension directory" do
    expect(entries.map(&:name)).to include("extension_fixture")
  end

  it "still discovers the built-in namespaces" do
    expect(entries.map(&:name)).to include("local", "workspace", "app")
  end

  it "mounts a verb from the extension directory" do
    entries
    expect(namespace_class.subcommand_classes).to have_key("visible")
  end

  it "does not mount a verb that reports itself unavailable" do
    entries
    expect(namespace_class.subcommand_classes).not_to have_key("hidden")
  end

  it "lists a group command as a root command of its group" do
    expect(entries.find { |entry| entry.name == "shown" }&.group).to eq("extension_group")
  end

  it "leaves out a group command that reports itself unavailable" do
    expect(entries.map(&:name)).not_to include("withheld")
  end

  it "refuses a namespace inside a group" do
    nesting = File.expand_path("../../../fixtures/group_namespace_commands", __dir__)
    Aethor::Extensions.register("nesting") { |extension| extension.commands_path(nesting) }
    expect { described_class.new.call }.to raise_error(TypeError, /namespace inside group nesting_group/)
  end

  it "resolves a public path inside the extension directory" do
    entries
    expect(Aethor::Cli::CommandLoader.command_class_for_public_path("extension_fixture visible"))
      .to be(namespace_class::Visible)
  end
end
