# frozen_string_literal: true

require "aethor/host/tool_catalog"

RSpec.describe Aethor::Host::ToolCatalog do
  let(:tool) { ->(name, required_by = nil) { Aethor::Config::Entries::Tool.new(name:, required_by:) } }

  before do
    allow(Aethor::Host::AdapterTools)
      .to receive(:tools)
      .and_return([tool.call("docker", "runtime docker"), tool.call("mise", "runtime manager mise")])
  end

  describe ".roots" do
    it "lists the tools of the adapters, then the extra ones of host.tools" do
      allow(Aethor::Config::PackSources).to receive(:host_tools).and_return([tool.call("jq")])
      expect(described_class.roots.map(&:name)).to eq(%w[docker mise jq])
    end

    it "lists a tool once when host.tools names one an adapter needs" do
      allow(Aethor::Config::PackSources).to receive(:host_tools).and_return([tool.call("docker"), tool.call("jq")])
      expect(described_class.roots.map(&:name)).to eq(%w[docker mise jq])
    end

    it "keeps the adapter's entry for a tool both name" do
      allow(Aethor::Config::PackSources).to receive(:host_tools).and_return([tool.call("docker")])
      expect(described_class.roots.first.required_by).to eq("runtime docker")
    end
  end
end
