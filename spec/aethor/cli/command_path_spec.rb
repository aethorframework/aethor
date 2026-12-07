# frozen_string_literal: true

RSpec.describe Aethor::Cli::CommandPath do
  before do
    Aethor::Cli::CommandLoader.load
  end

  it "omits the group segment for general commands" do
    expect(described_class.new(Aethor::Cli::Commands::Root::Doctor).namespace_segments).to eq([])
  end

  it "omits the group segment for runtime commands" do
    expect(described_class.new(Aethor::Cli::Commands::Local::Logs).namespace_segments).to eq([])
  end

  it "feeds the public CLI path of a group command" do
    expect(Aethor::Cli::Commands::Local::Plan.public_cli_path).to eq("plan")
  end

  it "ignores segments that are not command classes" do
    stray = Class.new
    stub_const("Aethor::Cli::Commands::Stray", stray)
    expect(described_class.new(stray).namespace_segments).to eq([])
  end

  context "with an extension namespace" do
    let(:reset) { CommunitySpecHelpers::ExtensionsReset.new }
    let(:directory) { File.expand_path("../../fixtures/extension_commands", __dir__) }

    around do |example|
      reset.call do
        Aethor::Extensions.register("sample") { |extension| extension.commands_path(directory) }
        Aethor::Cli::CommandLoader.load
        example.run
      end
    end

    it "prefixes its verbs with the namespace key" do
      expect(Aethor::Cli::Commands::ExtensionFixture::Visible.public_cli_path).to eq("extension_fixture visible")
    end
  end
end
