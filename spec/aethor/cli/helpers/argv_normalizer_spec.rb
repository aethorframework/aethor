# frozen_string_literal: true

require "aethor/cli/helpers/argv_normalizer"

RSpec.describe Aethor::Cli::Helpers::ArgvNormalizer do
  def normalize(*argv) = described_class.normalize(argv)

  it "moves a leading global option after a root command" do
    expect(normalize("-v", "profile")).to eq(%w[profile -v])
  end

  it "keeps the command arguments after the moved option" do
    expect(normalize("-v", "profile", "minimal")).to eq(%w[profile -v minimal])
  end

  it "moves a valued global option after a root command" do
    expect(normalize("-w", "/work", "plan")).to eq(%w[plan -w /work])
  end

  it "moves a leading global option after a command with options" do
    expect(normalize("-v", "doctor", "--fix")).to eq(%w[doctor -v --fix])
  end

  it "leaves an unknown command untouched" do
    expect(normalize("-v", "unknown")).to eq(%w[-v unknown])
  end

  it "joins a multi-token help target" do
    expect(normalize("help", "some", "path")).to eq(["help", "some path"])
  end
end
