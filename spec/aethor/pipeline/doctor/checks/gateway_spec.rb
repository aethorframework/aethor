# frozen_string_literal: true

require "aethor/pipeline/doctor/checks/gateway"

RSpec.describe Aethor::Pipeline::Doctor::Checks::Gateway do
  describe ".call" do
    subject(:finding) { described_class.call }

    let(:modules) { %w[postgres traefik] }
    let(:routes) { [] }
    let(:schema) { Aethor::Pipeline::Doctor::Schema }

    before do
      definition = instance_double(Aethor::Pipeline::Resolution::ResolvedDefinition, modules:)
      allow(Aethor::Pipeline::Resolution::Engine).to receive(:resolve_defaults).and_return(definition)
      allow(Aethor::Pipeline::Gateway::Table)
        .to receive(:build)
        .and_return(Aethor::Pipeline::Gateway::Table.new(routes))
    end

    context "without a gateway in the profile" do
      it "is ok" do
        expect(finding).to have_attributes(status: schema::STATUS_OK, message: "No API gateway in this profile")
      end
    end

    context "with a gateway in the profile" do
      let(:modules) { %w[postgres traefik traefik-gateway] }

      let(:routes) do
        route = { path: "/v1/carts", verbs: %w[get], version: "v1", service: "cart", port: 3000 }
        [Aethor::Pipeline::Gateway::Table::Route.new(**route)]
      end

      it "counts the paths it routes" do
        expect(finding.message).to eq("The API gateway at api routes 1 path")
      end
    end

    context "with one path and method in two services" do
      let(:modules) { %w[traefik traefik-gateway] }

      before do
        collision = Aethor::Pipeline::Gateway::Table::Collision.new("GET /v1/carts is declared by cart and pay")
        allow(Aethor::Pipeline::Gateway::Table).to receive(:build).and_raise(collision)
      end

      it "is an error naming both" do
        expect(finding)
          .to have_attributes(status: schema::STATUS_ERROR, message: "GET /v1/carts is declared by cart and pay")
      end
    end
  end

  describe ".section" do
    it { expect(described_class.section).to eq(:services) }
  end
end
