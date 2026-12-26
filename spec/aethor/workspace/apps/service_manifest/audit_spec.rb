# frozen_string_literal: true

require "tmpdir"
require "aethor/workspace/apps/service_manifest/audit"

RSpec.describe Aethor::Workspace::Apps::ServiceManifest::Audit do
  let(:path) { Dir.mktmpdir("service-audit-") }

  def manifest(spec: "", api: nil)
    body = +"apiVersion: aethorframework.org/v1\nkind: Service\n" \
      "metadata: { name: orders }\nspec:\n  runtime: rails\n#{spec}"
    body << "  api:\n#{api}" if api
    File.write(File.join(path, "aethor.yml"), body)
  end

  def swagger(*versions)
    versions.each do |version|
      FileUtils.mkdir_p(File.join(path, "swagger", version))
      FileUtils.touch(File.join(path, "swagger", version, "swagger.yaml"))
    end
  end

  def kinds(modules: nil)
    described_class.problems_for(path, repo_alias: "orders", modules:).map(&:kind)
  end

  after do
    FileUtils.remove_entry(path)
  end

  describe ".problems_for" do
    context "with a database engine the workspace's contract does not name" do
      before do
        allow(Aethor::Pipeline::Pack::LocalSource).to receive(:contract_engine).and_return("mysql")
      end

      it "reports the engine" do
        manifest(spec: "  database:\n    engine: postgresql\n")
        expect(described_class.problems_for(path, repo_alias: "orders").map(&:detail))
          .to eq(["postgresql (the workspace's contract is mysql)"])
      end

      it "accepts a service without a database" do
        manifest(spec: "  database:\n    engine: none\n")
        expect(kinds).to be_empty
      end
    end

    it "finds none without an aethor.yml" do
      expect(kinds).to be_empty
    end

    it "finds a metadata.name that is not the alias of the service" do
      manifest
      expect(described_class.problems_for(path, repo_alias: "sales"))
        .to contain_exactly(have_attributes(kind: :name_mismatch, detail: "orders"))
    end

    it "accepts a metadata.name that is the alias of the service" do
      manifest
      expect(described_class.problems_for(path, repo_alias: "orders")).to be_empty
    end

    it "finds none in a file that matches the documents" do
      swagger("v1", "v2")
      api = "    openapi: /api-docs/v2/swagger.yaml\n    versions:\n      " \
        "- { name: v1, openapi: /api-docs/v1/swagger.yaml }\n      - { name: v2, openapi: /api-docs/v2/swagger.yaml }\n"
      manifest(api:)
      expect(kinds).to be_empty
    end

    it "accepts one version declared by openapi alone" do
      swagger("v1")
      manifest(api: "    openapi: /api-docs/v1/swagger.yaml\n")
      expect(kinds).to be_empty
    end

    it "reports what the schema rejects" do
      manifest(spec: "  http: { port: 99999 }\n")
      expect(kinds).to eq([:invalid])
    end

    it "reports a key the schema does not know, as one to ignore" do
      manifest(spec: "  events: {}\n")
      expect(kinds).to eq([:unknown_key])
    end

    it "reports a version that has no document yet" do
      swagger("v1")
      api = "    openapi: /api-docs/v2/swagger.yaml\n    versions:\n      " \
        "- { name: v1, openapi: /api-docs/v1/swagger.yaml }\n      - { name: v2, openapi: /api-docs/v2/swagger.yaml }\n"
      manifest(api:)
      expect(described_class.problems_for(path, repo_alias: "orders").first.detail).to eq("declared v1, v2, found v1")
    end

    it "reports a document the manifest does not list" do
      swagger("v1", "v2")
      manifest(api: "    openapi: /api-docs/v1/swagger.yaml\n")
      expect(kinds).to eq([:versions_drift])
    end

    it "reports an openapi that is not one of the versions" do
      swagger("v1")
      api = "    openapi: /api-docs/v9/swagger.yaml\n    versions:\n      " \
        "- { name: v1, openapi: /api-docs/v1/swagger.yaml }\n"
      manifest(api:)
      expect(kinds).to include(:openapi_not_listed)
    end

    it "reports a version listed twice" do
      swagger("v1")
      api = "    openapi: /api-docs/v1/swagger.yaml\n    versions:\n      " \
        "- { name: v1, openapi: /api-docs/v1/swagger.yaml }\n      - { name: v1, openapi: /api-docs/v1/other.yaml }\n"
      manifest(api:)
      expect(kinds).to include(:duplicate_version)
    end

    it "reports a requirement the workspace has no module for" do
      manifest(spec: "  requires: [rabbitmq, kafka]\n")
      expect(described_class.problems_for(path, repo_alias: "orders", modules: %w[rabbitmq]).map(&:detail))
        .to eq(%w[kafka])
    end

    it "does not check requirements without the modules of the workspace" do
      manifest(spec: "  requires: [kafka]\n")
      expect(kinds).to be_empty
    end
  end

  describe ".audit" do
    let(:repo) { Struct.new(:name, :absolute_path, :present?).new("orders", path, true) }

    before do
      FileUtils.touch(File.join(path, "Gemfile"))
      FileUtils.mkdir_p(File.join(path, "config"))
      FileUtils.touch(File.join(path, "config/application.rb"))
    end

    it "leaves out a clone with no aethor.yml" do
      expect(described_class.audit(repositories: [repo]).repos).to be_empty
    end

    it "reports the problems of a clone with one" do
      manifest(spec: "  http: { port: 99999 }\n")
      expect(described_class.audit(repositories: [repo])).not_to be_clean
    end
  end
end
