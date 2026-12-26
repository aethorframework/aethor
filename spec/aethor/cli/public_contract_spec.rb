# frozen_string_literal: true

RSpec.describe Aethor::Cli::PublicContract do
  let(:all_paths) { described_class.section_keys.flat_map { |key| described_class.paths_for(key) } }

  it "orders the help sections by group" do
    expect(described_class.section_keys).to eq(%w[workspace local app root])
  end

  it "lists the workspace commands" do
    expect(described_class.paths_for("workspace")).to eq(%w[init add remove sync migrate])
  end

  it "lists the runtime commands" do
    expect(described_class.paths_for("local")).to eq(%w[up down restart status logs rebuild profile plan])
  end

  it "lists the application commands" do
    expect(described_class.paths_for("app")).to eq(%w[shell exec test debug])
  end

  it "keeps the general commands" do
    expect(described_class.paths_for("root")).to eq(%w[doctor help self-update implode])
  end

  it "gives every command one word and one name", :aggregate_failures do
    expect(all_paths).to eq(all_paths.uniq)
    expect(all_paths.grep(/\s/)).to be_empty
  end

  it "has no typed namespace of its own" do
    expect(described_class.typed_namespace_keys).to be_empty
  end

  context "with an extension namespace" do
    let(:reset) { CommunitySpecHelpers::ExtensionsReset.new }
    let(:directory) { File.expand_path("../../fixtures/extension_commands", __dir__) }

    around do |example|
      reset.call do
        Aethor::Extensions.register("sample") { |extension| extension.commands_path(directory) }
        example.run
      end
    end

    it "lists it after the groups" do
      expect(described_class.section_keys.last).to eq("extension_fixture")
    end

    it "knows it as a typed namespace" do
      expect(described_class.typed_namespace_keys).to eq(%w[extension_fixture])
    end

    it "lists its available commands with the namespace prefix" do
      expect(described_class.namespace_paths("extension_fixture")).to eq(["extension_fixture visible"])
    end
  end
end
