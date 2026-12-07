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
