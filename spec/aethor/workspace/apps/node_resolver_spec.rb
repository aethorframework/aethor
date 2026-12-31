# frozen_string_literal: true

require "aethor/workspace/apps/node_resolver"

RSpec.describe Aethor::Workspace::Apps::NodeResolver do
  let(:registry) { Aethor::Pipeline::Modules::Registry.load }
  let(:running) { %w[postgres redis jaeger otel] }
  let(:sites) { %w[aethor_site_api_docs] }
  let(:resolver) { Aethor::Workspace::Apps::AppResolver }

  before do
    allow(Aethor::Pipeline::Graph::Builder).to receive(:build_defaults)
    allow(Aethor::Pipeline::Modules::Binder).to receive(:bind)
    allow(Aethor::Pipeline::Rendering::ComposeDocumentSelector)
      .to receive(:select)
      .and_return(running.map { |name| registry.find(name) })
    allow(Aethor::Pipeline::Rendering::WorkspaceApps::StaticSites).to receive(:services).and_return(sites)
    allow(resolver).to receive(:names).and_return(%w[cart])
    allow(resolver).to receive(:resolve) { |application:, **| application == "cart" ? [:ok, "cart"] : :unknown }
  end

  describe ".resolve" do
    it "takes a service of workspace.yml as the application resolver does" do
      expect(described_class.resolve(name: "cart")).to eq([:ok, "cart"])
    end

    it "takes a capability the stack runs by its Compose service" do
      expect(described_class.resolve(name: "postgres")).to eq([:ok, "postgres"])
    end

    it "takes the Compose service of a site the stack serves" do
      expect(described_class.resolve(name: "aethor_site_api_docs")).to eq([:ok, "aethor_site_api_docs"])
    end

    it "does not take the service of a site that is not served" do
      expect(described_class.resolve(name: "aethor_site_blog")).to eq(:unknown)
    end

    it "takes it by what it provides" do
      expect(described_class.resolve(name: "database")).to eq([:ok, "postgres"])
    end

    it "takes a name with spaces around it" do
      expect(described_class.resolve(name: " redis ")).to eq([:ok, "redis"])
    end

    it "does not take a capability the stack does not run" do
      expect(described_class.resolve(name: "mailpit")).to eq(:unknown)
    end

    it "does not take a name nothing answers to" do
      expect(described_class.resolve(name: "databse")).to eq(:unknown)
    end

    it "asks for a module when several provide the capability" do
      expect(described_class.resolve(name: "tracing")).to eq(:ambiguous_capability)
    end

    it "keeps what the application resolver says outside a checkout" do
      allow(resolver).to receive(:resolve).and_return(:outside)
      expect(described_class.resolve).to eq(:outside)
    end

    it "keeps the service of the checkout around the directory" do
      allow(resolver).to receive(:resolve).and_return([:ok, "cart"])
      expect(described_class.resolve(cwd: "/work/cart")).to eq([:ok, "cart"])
    end

    context "when a service and a capability share a name" do
      let(:running) { %w[redis] }

      before do
        allow(resolver).to receive(:resolve).with(application: "redis", cwd: anything).and_return([:ok, "redis"])
      end

      it "takes the service" do
        expect(described_class.resolve(name: "redis")).to eq([:ok, "redis"])
      end
    end
  end

  describe ".services" do
    it "lists the Compose services of the capabilities the stack runs and of its sites" do
      expect(described_class.services).to eq(running + sites)
    end
  end

  describe ".providers" do
    it "lists the services that provide a capability" do
      expect(described_class.providers("tracing")).to contain_exactly("jaeger", "otel")
    end

    it "lists none for a capability nothing provides" do
      expect(described_class.providers("nothing")).to be_empty
    end
  end
end
