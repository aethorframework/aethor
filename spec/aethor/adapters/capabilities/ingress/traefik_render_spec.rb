# frozen_string_literal: true

require "aethor/adapters/capabilities/ingress/traefik"
require "aethor/pipeline/networking/ingress_plan"

RSpec.describe Aethor::Adapters::Capabilities::Ingress::TraefikRender do
  let(:traefik) { Aethor::Adapters::Capabilities::Ingress::Traefik }

  let(:compose) do
    { "services" => { "traefik" => { "command" => [] }, "cart" => { "labels" => { "app" => "cart" } } } }
  end

  describe ".call" do
    it "reads services under string keys and keeps their labels" do
      route = Aethor::Pipeline::Networking::IngressPlan::Route.new(service_key: "cart", host: "cart.test", port: 3000)
      plan = Aethor::Pipeline::Networking::IngressPlan.for("traefik", routes: [route])
      described_class.call(compose, plan, labels: traefik)
      expect(compose.dig("services", "cart", "labels")).to include("app" => "cart", "traefik.enable" => "true")
    end

    it "leaves the document alone without an ingress service" do
      plan = Aethor::Pipeline::Networking::IngressPlan.for("caddy", namespace: "cart")
      expect(described_class.call(compose, plan, labels: traefik)).to be(compose)
    end
  end
end
