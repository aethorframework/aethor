# frozen_string_literal: true

require "aethor/pipeline/networking/ingress_plan"

RSpec.describe Aethor::Pipeline::Networking::IngressPlan do
  describe ".for" do
    subject(:plan) { described_class.for("traefik", dashboard_host: "traefik.cart.test") }

    it "keeps the parts it is given" do
      expect(plan).to have_attributes(ingress: "traefik", dashboard_host: "traefik.cart.test")
    end

    it "has nothing to do for the others" do
      expect(plan).to have_attributes(namespace: nil, socket: nil, routes: [], tcp_routes: [])
    end
  end

  describe "::Route" do
    it "names its service in its fields" do
      route = described_class::Route.new(service_key: :cart, host: "cart.test", port: 3000)
      expect(route.fields).to eq(name: "cart", host: "cart.test", port: 3000)
    end
  end
end
