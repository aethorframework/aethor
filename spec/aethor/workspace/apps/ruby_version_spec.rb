# frozen_string_literal: true

require "tmpdir"
require "aethor/workspace/apps/ruby_version"

RSpec.describe Aethor::Workspace::Apps::RubyVersion do
  let(:dir) { Dir.mktmpdir("ruby-version-") }

  def pin(content, file = ".ruby-version")
    File.write(File.join(dir, file), content)
  end

  after do
    FileUtils.remove_entry(dir)
  end

  it "reads a bare version" do
    pin("4.0.10\n")
    expect(described_class.read(dir)).to eq("4.0.10")
  end

  it "drops the ruby- engine prefix" do
    pin("ruby-4.0.10\n")
    expect(described_class.read(dir)).to eq("4.0.10")
  end

  it "builds the mise tool spec without the prefix" do
    pin("ruby-4.0.10\n")
    expect(described_class.tool_specs(dir)).to eq(["ruby@4.0.10"])
  end

  it "falls back to .tool-versions" do
    pin("nodejs 22\nruby 3.4.1\n", ".tool-versions")
    expect(described_class.read(dir)).to eq("3.4.1")
  end

  it "is nil without a pin" do
    expect(described_class.read(dir)).to be_nil
  end
end
