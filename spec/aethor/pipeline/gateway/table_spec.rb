# frozen_string_literal: true

require "aethor/pipeline/gateway/table"

RSpec.describe Aethor::Pipeline::Gateway::Table do
  describe ".build" do
    subject(:table) { described_class.build(root) }

    include_context "with a seeded pack"

    let(:workspace) do
      remote = ->(name) { { "repository" => { "remote" => "git@github.com:example/#{name}.git" } } }
      {
        "apiVersion" => "aethorframework.org/v1alpha1",
        "kind" => "Workspace",
        "metadata" => { "name" => "sample" },
        "services" => %w[cart pay].to_h { |name| [name, remote.call(name)] },
        "capabilities" => {},
      }
    end

    # A checkout of +name+ whose documents declare +versions+ (a version => its paths, a path => its methods).
    def clone(name, port: nil, **versions)
      write_manifest(name, port)
      versions.each { |version, paths| write_document(name, version.to_s, paths) }
    end

    def write_manifest(name, port)
      http = port ? "\n  http:\n    port: #{port}" : ""
      write(File.join(name, "aethor.yml"), <<~YAML)
        apiVersion: aethorframework.org/v1
        kind: Service
        metadata:
          name: #{name}
        spec:
          runtime: rails#{http}
      YAML
    end

    def write_document(name, version, paths)
      operations = paths.transform_values { |verbs| verbs.product([{}]).to_h }
      write(File.join(name, "swagger", version, "swagger.yaml"), { "paths" => operations }.to_yaml)
    end

    # @param relative [String] a path under the product root
    def write(relative, body)
      file = File.join(File.expand_path(root), relative)
      FileUtils.mkdir_p(File.dirname(file))
      File.write(file, body)
    end

    before do
      File.write(File.join(pack_dir, "workspace.yml"), workspace.to_yaml)
    end

    around do |example|
      CommunitySpecHelpers::EnvScope.new.with("AETHOR_ALLOW_TEMP_PRODUCT_ROOT" => "1") { example.run }
    end

    context "with two services" do
      before do
        clone("cart", v1: { "/v1/carts" => %w[get post] })
        clone("pay", port: 4000, v1: { "/v1/invoices/{id}" => %w[get] })
      end

      it "routes each path template to its service" do
        expect(table.routes.map { |route| route.to_h.values })
          .to eq([["/v1/carts", %w[get post], "v1", "cart", 3000], ["/v1/invoices/{id}", %w[get], "v1", "pay", 4000]])
      end
    end

    context "with two API versions" do
      before do
        clone("cart", v1: { "/v1/carts" => %w[get] }, v2: { "/v2/carts" => %w[get] })
      end

      it "takes both" do
        expect(table.routes.map(&:version)).to eq(%w[v1 v2])
      end
    end

    context "with path items that are not operations" do
      before do
        clone("cart", v1: { "/v1/carts" => %w[get parameters summary] })
      end

      it "keeps only the methods" do
        expect(table.routes.first.verbs).to eq(%w[get])
      end
    end

    context "without the checkout of a service" do
      before do
        clone("cart", v1: { "/v1/carts" => %w[get] })
      end

      it "leaves the service out" do
        expect(table.routes.map(&:service).uniq).to eq(%w[cart])
      end
    end

    context "with one path and method in two services" do
      before do
        clone("cart", v1: { "/v1/carts" => %w[get] })
        clone("pay", v1: { "/v1/carts" => %w[get] })
      end

      it "refuses it, naming both" do
        expect { table }
          .to raise_error(described_class::Collision, /\AGET \/v1\/carts is declared by cart and pay; one path/)
      end
    end

    context "with one path and different methods in two services" do
      before do
        clone("cart", v1: { "/v1/carts" => %w[get] })
        clone("pay", v1: { "/v1/carts" => %w[post] })
      end

      it "routes each method to its service" do
        expect(table.routes.map(&:service)).to eq(%w[cart pay])
      end
    end
  end

  describe "#to_h" do
    let(:fields) do
      {
        "path" => "/v1/carts",
        "verbs" => %w[get],
        "version" => "v1",
        "service" => "cart",
        "port" => 3000,
      }
    end

    it "gives the routes with string keys" do
      route = described_class::Route.new(**fields.transform_keys(&:to_sym))
      expect(described_class.new([route]).to_h).to eq("routes" => [fields])
    end
  end
end
