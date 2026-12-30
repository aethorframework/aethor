# frozen_string_literal: true

require "aethor/cli/concerns/resolves_apps_application"

RSpec.describe Aethor::Cli::Concerns::ResolvesAppsApplication do
  let(:host) { host_class.new }
  let(:resolver) { Aethor::Workspace::Apps::AppResolver }
  let(:only_app) { [:ok, "cart"] }

  let(:host_class) do
    Class.new do
      include Aethor::Cli::Concerns::ResolvesAppsApplication

      def split(args) = application_and_args(args)

      def optional(app) = optional_application(app)

      def required(app) = required_application(app)

      def optional_target(node) = optional_node(node)

      def named_target(node) = named_node(node)
    end
  end

  before do
    allow(resolver).to receive(:known?) { |name| %w[cart orders].include?(name) }
    allow(resolver).to receive_messages(names: %w[cart orders], resolve_one: only_app)
    allow(resolver).to receive(:resolve).and_return(:outside)
  end

  describe "#application_and_args" do
    it "takes a leading service name as the application" do
      allow(resolver).to receive(:resolve_one).with(application: "orders").and_return([:ok, "orders"])
      expect(host.split(%w[orders bin/rails db:migrate])).to eq(["orders", %w[bin/rails db:migrate]])
    end

    it "keeps every argument when the first one is not a service" do
      expect(host.split(%w[spec/models --fail-fast])).to eq(["cart", %w[spec/models --fail-fast]])
    end
  end

  describe "#optional_application" do
    it "targets the whole stack outside every checkout" do
      expect(host.optional(nil)).to be_nil
    end
  end

  describe "#optional_node" do
    let(:nodes) { Aethor::Workspace::Apps::NodeResolver }

    before do
      allow(nodes).to receive_messages(resolve: :outside, services: %w[postgres redis], providers: %w[jaeger otel])
    end

    it "targets the whole stack outside every checkout" do
      expect(host.optional_target(nil)).to be_nil
    end

    it "targets a capability of the stack" do
      allow(nodes).to receive(:resolve).with(name: "database").and_return([:ok, "postgres"])
      expect(host.optional_target("database")).to eq("postgres")
    end

    it "lists what the stack runs when nothing answers to the name" do
      allow(nodes).to receive(:resolve).with(name: "databse").and_return(:unknown)
      expect { host.optional_target("databse") }
        .to raise_error(Thor::Error, /Unknown application or capability databse.*cart, orders.*postgres, redis/)
    end

    it "names the modules when several provide the capability" do
      allow(nodes).to receive(:resolve).with(name: "tracing").and_return(:ambiguous_capability)
      expect { host.optional_target("tracing") }.to raise_error(Thor::Error, /name one of: jaeger, otel/)
    end
  end

  describe "#named_node" do
    let(:nodes) { Aethor::Workspace::Apps::NodeResolver }

    it "targets every service without a name" do
      expect(host.named_target(" ")).to be_nil
    end

    it "targets a capability of the stack" do
      allow(nodes).to receive(:resolve).with(name: "redis").and_return([:ok, "redis"])
      expect(host.named_target("redis")).to eq("redis")
    end
  end

  describe "#required_application" do
    let(:only_app) { :outside }

    it "asks for one of the listed names when it cannot choose" do
      expect { host.required(nil) }.to raise_error(Thor::Error, /name one of: cart, orders/)
    end

    it "refuses a name workspace.yml does not list" do
      allow(resolver).to receive(:resolve_one).with(application: "billing").and_return(:unknown)
      expect { host.required("billing") }.to raise_error(Thor::Error, /Unknown application billing/)
    end
  end
end
