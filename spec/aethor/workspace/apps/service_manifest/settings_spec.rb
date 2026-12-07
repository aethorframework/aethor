# frozen_string_literal: true

require "aethor/workspace/apps/service_manifest"

RSpec.describe Aethor::Workspace::Apps::ServiceManifest::Settings do
  describe ".defaults" do
    it "are the values the stack rendered every service with before the manifest" do
      expect(described_class.defaults).to have_attributes(
        dockerfile: "Dockerfile.dev", workdir: "/rails", port: 3000, health: "/up", database: "postgresql",
      )
    end

    it "declare no requirement and no API" do
      expect(described_class.defaults).to have_attributes(requires: [], openapi: nil, versions: [])
    end
  end

  describe ".from" do
    let(:declared) do
      {
        "build" => { "dockerfile" => "Dockerfile.local", "workdir" => "/app" },
        "http" => { "port" => 4000, "health" => "/healthz" },
        "database" => { "engine" => "none" },
        "requires" => ["rabbitmq"],
      }
    end

    it "takes the build and the HTTP values the spec declares" do
      expect(described_class.from(declared))
        .to have_attributes(dockerfile: "Dockerfile.local", workdir: "/app", port: 4000, health: "/healthz")
    end

    it "takes the database and the requirements the spec declares" do
      expect(described_class.from(declared)).to have_attributes(database: "none", requires: ["rabbitmq"])
    end

    it "takes the API documents" do
      api = {
        "openapi" => "/api-docs/v2/swagger.yaml",
        "versions" => [{ "name" => "v2", "openapi" => "/api-docs/v2/swagger.yaml" }],
      }
      expect(described_class.from("api" => api)).to have_attributes(openapi: api["openapi"], versions: api["versions"])
    end
  end

  describe "#database?" do
    it "is true by default" do
      expect(described_class.defaults.database?).to be(true)
    end

    it "is false for engine none" do
      expect(described_class.from("database" => { "engine" => "none" }.freeze).database?).to be(false)
    end
  end
end
