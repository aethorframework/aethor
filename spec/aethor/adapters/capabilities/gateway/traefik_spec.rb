# frozen_string_literal: true

require "aethor/adapters/capabilities/gateway/traefik"
require "aethor/pipeline/gateway/table"

RSpec.describe Aethor::Adapters::Capabilities::Gateway::Traefik do
  describe ".subdomain" do
    it "answers at api" do
      expect(described_class.subdomain).to eq("api")
    end
  end

  describe ".module_name" do
    it "differs from the ingress's module" do
      expect(described_class.module_name).to eq("traefik-gateway")
    end
  end

  describe ".route_config" do
    subject(:config) { described_class.route_config(Aethor::Pipeline::Gateway::Table.new(routes)) }

    let(:defaults) { { version: "v1", service: "cart", port: 3000 } }
    let(:routers) { config.dig("http", "routers") }

    let(:routes) do
      [
        { path: "/v1/carts/{id}", verbs: %w[get patch] },
        { path: "/v1/carts/new", verbs: %w[get] },
        { path: "/v1/invoices/{id}", verbs: %w[get], service: "pay", port: 4000 },
      ].map { |fields| Aethor::Pipeline::Gateway::Table::Route.new(**defaults, **fields) }
    end

    it "routes a path template and its methods" do
      expect(routers.fetch("cart-1")["rule"])
        .to eq("PathRegexp(`^/v1/carts/[^/]+$`) && (Method(`GET`) || Method(`PATCH`))")
    end

    it "listens on the web entrypoint" do
      expect(routers.values.map { |router| router["entryPoints"] }.uniq).to eq([["web"]])
    end

    it "sends each route to its service" do
      expect(routers.transform_values { |router| router["service"] })
        .to eq("cart-1" => "cart", "cart-2" => "cart", "pay-3" => "pay")
    end

    it "ranks a literal segment over a parameter" do
      expect(routers.fetch("cart-2")["priority"]).to be > routers.fetch("cart-1")["priority"]
    end

    it "points each service at its app's port" do
      expect(config.dig("http", "services")).to eq(
        "cart" => { "loadBalancer" => { "servers" => [{ "url" => "http://cart:3000" }] } },
        "pay" => { "loadBalancer" => { "servers" => [{ "url" => "http://pay:4000" }] } },
      )
    end

    context "with a regexp character in a literal segment" do
      let(:routes) do
        [Aethor::Pipeline::Gateway::Table::Route.new(**defaults, path: "/v1/files.json", verbs: %w[get])]
      end

      it "escapes it" do
        expect(routers.fetch("cart-1")["rule"]).to start_with("PathRegexp(`^/v1/files\\.json$`)")
      end
    end
  end
end
