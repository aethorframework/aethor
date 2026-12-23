# frozen_string_literal: true

require "tmpdir"
require "aethor/workspace/apps/service_manifest"
require "aethor/workspace/apps/service_manifest/api_versions"

RSpec.describe Aethor::Workspace::Apps::ServiceManifest::ApiVersions do
  subject(:versions) { described_class.new(path, settings) }

  let(:path) { Dir.mktmpdir("api-versions-") }
  let(:api) { {} }
  let(:settings) { Aethor::Workspace::Apps::ServiceManifest::Settings.from("api" => api) }

  def swagger(*names)
    names.each do |name|
      FileUtils.mkdir_p(File.join(path, "swagger", name))
      FileUtils.touch(File.join(path, "swagger", name, "swagger.yaml"))
    end
  end

  after do
    FileUtils.remove_entry(path)
  end

  describe "#declared" do
    let(:api) { { "versions" => [{ "name" => "v10" }, { "name" => "v2" }] } }

    it "sorts the declared versions by number" do
      expect(versions.declared).to eq(%w[v2 v10])
    end
  end

  describe "#found" do
    it "lists the folders that have a document, by number" do
      swagger("v10", "v2")
      expect(versions.found).to eq(%w[v2 v10])
    end
  end

  describe "#names" do
    it "gives the declared versions when there are some" do
      swagger("v1", "v2")
      api["openapi"] = "/api-docs/v1/swagger.yaml"
      expect(versions.names).to eq(%w[v1])
    end

    it "gives the found versions when none is declared" do
      swagger("v1")
      expect(versions.names).to eq(%w[v1])
    end
  end

  describe "#document" do
    it "gives the path of the document of a version the checkout has" do
      swagger("v1")
      expect(versions.document("v1")).to eq(File.join(path, "swagger/v1/swagger.yaml"))
    end

    it "gives nil for a version the checkout does not have" do
      expect(versions.document("v1")).to be_nil
    end
  end
end
