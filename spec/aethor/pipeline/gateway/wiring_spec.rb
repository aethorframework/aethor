# frozen_string_literal: true

require "tmpdir"
require "aethor/pipeline/gateway/wiring"

RSpec.describe Aethor::Pipeline::Gateway::Wiring do
  describe ".write" do
    subject(:written) { described_class.write({ services: }, directory:, product_root: "/product") }

    let(:directory) { Dir.mktmpdir("gateway-wiring") }
    let(:gateway_files) { File.join(directory, "gateway") }

    let(:table) do
      route = Aethor::Pipeline::Gateway::Table::Route.new(
        path: "/v1/carts",
        verbs: %w[get],
        version: "v1",
        service: "cart",
        port: 3000,
      )
      Aethor::Pipeline::Gateway::Table.new([route])
    end

    before do
      allow(Aethor::Pipeline::Gateway::Table).to receive(:build).with("/product").and_return(table)
    end

    after do
      FileUtils.rm_rf(directory)
    end

    context "with a gateway in the stack" do
      let(:services) { { "traefik-gateway": {} } }

      it "writes the routes and the table" do
        written
        expect(Dir.children(gateway_files).sort).to eq(%w[routes.yml table.json])
      end

      it "writes the adapter's configuration" do
        written
        expect(YAML.safe_load_file(File.join(gateway_files, "routes.yml")).dig("http", "services").keys).to eq(%w[cart])
      end

      it "returns the table" do
        expect(written).to eq(table)
      end
    end

    context "with the gateway named by a string" do
      let(:services) { { "traefik-gateway" => {} } }

      it "finds the gateway" do
        expect(written).to eq(table)
      end
    end

    context "without a gateway in the stack" do
      let(:services) { { traefik: {} } }

      it "returns nil" do
        expect(written).to be_nil
      end

      it "writes nothing" do
        written
        expect(Dir.exist?(gateway_files)).to be(false)
      end
    end
  end
end
