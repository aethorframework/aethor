# frozen_string_literal: true

require "aethor/pipeline/runtime/workspace_claims"

RSpec.describe Aethor::Pipeline::Runtime::WorkspaceClaims::Services do
  include TmpRoot

  subject(:services) { described_class.new(-> { artifact }) }

  let(:artifact) { Pathname(File.join(root, "platform.compose.yml")) }
  let(:workspace) { Struct.new(:services).new(%w[web shop].map { |name| Struct.new(:name).new(name) }) }

  let(:compose) do
    <<~YAML
      services:
        web:
          depends_on:
            api:
              condition: service_healthy
        api:
          depends_on: [db]
        db: {}
        proxy: {}
    YAML
  end

  before do
    File.write(artifact, compose)
    allow(Aethor::Pipeline::Pack::Workspace::Parser).to receive(:load).and_return(workspace)
  end

  describe "#closure" do
    it "gives a service and what it depends on, through every level" do
      expect(services.closure("web")).to contain_exactly("web", "api", "db")
    end

    it "gives only the service when it depends on nothing" do
      expect(services.closure("proxy")).to eq(["proxy"])
    end

    it "gives every node for no service" do
      expect(services.closure(nil)).to contain_exactly("web", "api", "db", "proxy", "shop")
    end

    it "adds a service nobody knows to every node" do
      expect(services.closure("ghost")).to contain_exactly("web", "api", "db", "proxy", "shop", "ghost")
    end

    it "gives every node for a service the render does not have" do
      expect(services.closure("shop")).to contain_exactly("web", "api", "db", "proxy", "shop")
    end

    context "when there is no render" do
      before do
        FileUtils.rm_f(artifact)
      end

      it "gives every node it knows, the declared ones" do
        expect(services.closure("web")).to eq(%w[web shop])
      end
    end

    context "when the render is not readable" do
      let(:compose) { "services: [" }

      it "gives every node it knows" do
        expect(services.closure("web")).to eq(%w[web shop])
      end
    end

    context "when a dependency is a list" do
      let(:compose) { "services:\n  web:\n    depends_on: [db]\n  db: {}\n" }

      it "follows it" do
        expect(services.closure("web")).to contain_exactly("web", "db")
      end
    end
  end

  describe "#nodes" do
    it "gives the services of the render and the declared ones, once" do
      expect(services.nodes).to contain_exactly("web", "api", "db", "proxy", "shop")
    end
  end

  describe "#pick" do
    it "gives the service alone" do
      expect(services.pick("web", %w[other])).to eq(%w[web])
    end

    it "gives the others for no service" do
      expect(services.pick(nil, %w[other])).to eq(%w[other])
    end
  end

  describe "#declared" do
    it "gives the services of workspace.yml" do
      expect(services.declared).to eq(%w[web shop])
    end

    it "gives none when the workspace is not valid" do
      allow(Aethor::Pipeline::Pack::Workspace::Parser)
        .to receive(:load)
        .and_raise(Aethor::Pipeline::Pack::ValidationError, ["no pack"])
      expect(services.declared).to eq([])
    end
  end

  describe "::DependsOn.names" do
    it "reads a map" do
      expect(described_class::DependsOn.names("depends_on" => { "db" => { "condition" => "x" } })).to eq(%w[db])
    end

    it "reads a list" do
      expect(described_class::DependsOn.names("depends_on" => %w[db cache])).to eq(%w[db cache])
    end

    it "gives none for a service that depends on nothing" do
      expect(described_class::DependsOn.names(nil)).to eq([])
    end
  end
end
