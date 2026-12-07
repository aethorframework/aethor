# frozen_string_literal: true

require "tmpdir"

RSpec.describe Aethor::Workspace::Apps::Contract::Standardize::WorkspaceRemove do
  let(:dir) { Dir.mktmpdir("workspace-remove") }
  let(:path) { File.join(dir, "workspace.yml") }
  let(:result) { described_class.new(path:, app_alias: "pay").write }

  let(:body) do
    <<~YAML
      apiVersion: aethorframework.org/v1alpha1
      services:
        # the first one
        cart:
          repository:
            remote: git@github.com:acme/cart.git
            branch: main

        pay:
          repository:
            remote: git@github.com:acme/pay.git
            branch: main
          displayName: Manager
        orders:
          repository:
            remote: git@github.com:acme/orders.git
            branch: main

      policy:
        keep: true
    YAML
  end

  before do
    File.write(path, body)
  end

  after do
    FileUtils.remove_entry(dir)
  end

  it "reports the entry as removed" do
    expect(result.status).to eq(:changed)
  end

  it "takes the whole entry out, with its extra keys" do
    result
    expect(File.read(path)).not_to include("pay", "Manager")
  end

  it "leaves the other entries, the comments and the keys after the map as they were" do
    result
    expect(File.read(path)).to include("# the first one", "cart:", "orders:", "policy:\n  keep: true")
  end

  it "leaves a file that still parses" do
    result
    expect(YAML.safe_load_file(path).fetch("services").keys).to eq(%w[cart orders])
  end

  it "keeps the blank line that separated the entry from the one before it" do
    result
    expect(File.read(path)).to include("branch: main\n\n  orders:")
  end

  it "removes the last entry without touching the next key" do
    described_class.new(path:, app_alias: "orders").write
    expect(File.read(path)).to end_with("displayName: Manager\n\npolicy:\n  keep: true\n")
  end

  it "says an alias that is not listed is unknown" do
    expect(described_class.new(path:, app_alias: "nope").write.status).to eq(:unknown_alias)
  end

  it "leaves the file alone for an unknown alias" do
    described_class.new(path:, app_alias: "nope").write
    expect(File.read(path)).to eq(body)
  end

  it "does not match an alias that is only a prefix of another" do
    expect(described_class.new(path:, app_alias: "mng").call.status).to eq(:unknown_alias)
  end

  it "reports a missing file" do
    expect(described_class.new(path: File.join(dir, "none.yml"), app_alias: "cart").write.status).to eq(:missing_file)
  end

  it "previews without writing" do
    described_class.new(path:, app_alias: "pay").call
    expect(File.read(path)).to eq(body)
  end
end
