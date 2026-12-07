# frozen_string_literal: true

RSpec.describe Aethor::Cli::CommandLoader::PublicPath do
  it "resolves a built-in command" do
    expect(described_class.resolve("local plan")).to be(Aethor::Cli::Commands::Local::Plan)
  end

  it "refuses a namespace no directory provides" do
    expect { described_class.resolve("unknown_ns verb") }
      .to raise_error(ArgumentError, /command namespace "unknown_ns" is not available in this installation/)
  end

  it "refuses a path token with separators" do
    expect { described_class.resolve("local ../x") }
      .to raise_error(ArgumentError, /unsupported public command path token/)
  end

  it "refuses a blank path" do
    expect { described_class.resolve(" ") }.to raise_error(ArgumentError, /blank alias path/)
  end
end
