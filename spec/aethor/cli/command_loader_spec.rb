# frozen_string_literal: true

RSpec.describe Aethor::Cli::CommandLoader do
  subject(:entries) { described_class.load }

  let(:names) { entries.map(&:name) }

  let(:built_in) do
    Dir.children(described_class::CommandsPath::COMMANDS_PATH).grep(/\.rb\z/).map { |file| File.basename(file, ".rb") }
  end

  it "discovers the built-in local namespaces" do
    expect(names).to include("local", "workspace", "app")
  end

  it "discovers only built-in namespaces when no extension is registered" do
    expect(entries.select(&:namespace).map(&:name) - built_in).to be_empty
  end

  it "resolves local commands" do
    expect(described_class.command_class_for_public_path("local plan")).to be_a(Class)
  end

  it "refuses a namespace no directory provides" do
    expect { described_class.command_class_for_public_path("unknown_namespace verb") }
      .to raise_error(ArgumentError, /not available in this installation/)
  end
end
