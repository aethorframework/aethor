# frozen_string_literal: true

require "aethor/workspace/status_facts"

RSpec.describe Aethor::Workspace::StatusFacts do
  describe ".workspace_name" do
    it "is the name workspace.yml gives" do
      metadata = Struct.new(:name).new("kataxna")
      allow(Aethor::Pipeline::Pack::Workspace::Parser).to receive(:load).and_return(Struct.new(:metadata).new(metadata))
      expect(described_class.workspace_name).to eq("kataxna")
    end

    it "is the directory's name when workspace.yml cannot be read" do
      allow(Aethor::Pipeline::Pack::Workspace::Parser).to receive(:load).and_raise(Errno::ENOENT)
      allow(Aethor::Pipeline::ProductRoot).to receive(:current).and_return("/work/shop")
      expect(described_class.workspace_name).to eq("shop")
    end
  end

  describe ".profile" do
    before do
      allow(Aethor::Pipeline::ProductRoot).to receive(:current).and_return("/work/shop")
    end

    it "is the profile this machine selected" do
      allow(Aethor::Pipeline::Pack::ProfileSelection).to receive(:read).with("/work/shop").and_return("lean")
      expect(described_class.profile).to eq("lean")
    end

    it "is the default one without a selection" do
      allow(Aethor::Pipeline::Pack::ProfileSelection).to receive(:read).and_return(nil)
      expect(described_class.profile).to eq("default")
    end
  end

  describe ".services" do
    it "are those of workspace.yml, then those of the stack" do
      allow(Aethor::Workspace::Apps::AppResolver).to receive(:names).and_return(%w[cart])
      allow(Aethor::Workspace::Apps::NodeResolver).to receive(:services).and_return(%w[postgres])
      expect(described_class.services).to eq(%w[cart postgres])
    end

    it "are none when the workspace cannot be read" do
      allow(Aethor::Workspace::Apps::AppResolver).to receive(:names).and_raise(Errno::ENOENT)
      expect(described_class.services).to eq([])
    end
  end

  describe ".targets" do
    it "gives each target's name with its report" do
      report = StatusTargets.report
      allow(Aethor::Extensions).to receive(:targets).and_return([Struct.new(:name, :report).new(:edge, report)])
      expect(described_class.targets).to eq([["edge", report]])
    end
  end

  describe ".host_url" do
    it "is the address of the first target of the host that has one" do
      targets = [StatusTargets.edge, ["console", StatusTargets.report(scope: :host, url: "https://console.localhost")]]
      expect(described_class.host_url(targets)).to eq("https://console.localhost")
    end

    it "is none when no target of the host gives one" do
      expect(described_class.host_url([["docs", StatusTargets.report(url: "https://docs.localhost")]])).to be_nil
    end
  end

  describe ".drifted" do
    let(:drift) { Aethor::Pipeline::Runtime::PlatformStack::ContainerDrift }

    before do
      allow(drift).to receive(:hash_in).with("hash=old").and_return("old")
    end

    it "compares the hash of each container with the rendered file" do
      allow(drift).to receive(:of_platform_stack).and_return(%w[cart])
      described_class.drifted([Struct.new(:service, :labels).new("cart", "hash=old")])
      expect(drift).to have_received(:of_platform_stack).with("cart" => "old")
    end

    it "is none when the runtime cannot be asked" do
      allow(drift).to receive(:of_platform_stack).and_raise(Errno::ENOENT)
      expect(described_class.drifted([])).to eq([])
    end
  end

  describe ".moved" do
    let(:path) { instance_double(Pathname, file?: true) }

    before do
      allow(Aethor::Pipeline::Runtime::Discovery).to receive(:default_compose_path).and_return(path)
    end

    it "names the inputs that moved since the render" do
      allow(Aethor::Pipeline::Runtime::RenderInputs).to receive(:changed).with(path).and_return(%w[host.yml])
      expect(described_class.moved).to eq(%w[host.yml])
    end

    it "is none while the stack is not rendered" do
      allow(path).to receive(:file?).and_return(false)
      expect(described_class.moved).to eq([])
    end
  end
end
