# frozen_string_literal: true

require "tmpdir"
require "aethor/workspace/apps/service_manifest"
require "aethor/workspace/apps/service_manifest/api_check"

RSpec.describe Aethor::Workspace::Apps::ServiceManifest::ApiCheck do
  let(:path) { Dir.mktmpdir("api-check-") }

  def swagger(*versions)
    versions.each do |version|
      FileUtils.mkdir_p(File.join(path, "swagger", version))
      FileUtils.touch(File.join(path, "swagger", version, "swagger.yaml"))
    end
  end

  def problems(api)
    settings = Aethor::Workspace::Apps::ServiceManifest::Settings.from("api" => api)
    described_class.new(path, settings).problems
  end

  def version(name)
    {
      "name" => name,
      "openapi" => "/api-docs/#{name}/swagger.yaml",
    }
  end

  after do
    FileUtils.remove_entry(path)
  end

  describe "#problems" do
    it "finds none when the versions are the documents" do
      swagger("v1", "v2")
      expect(problems("openapi" => "/api-docs/v2/swagger.yaml", "versions" => [version("v1"), version("v2")]))
        .to be_empty
    end

    it "finds none for one version declared by openapi alone" do
      swagger("v1")
      expect(problems("openapi" => "/api-docs/v1/swagger.yaml")).to be_empty
    end

    it "sorts versions by number, not by text" do
      swagger("v2", "v10")
      expect(problems("openapi" => "/api-docs/v10/swagger.yaml", "versions" => [version("v2"), version("v10")]))
        .to be_empty
    end

    it "reports a document that is not declared" do
      swagger("v1", "v2")
      expect(problems("openapi" => "/api-docs/v1/swagger.yaml"))
        .to contain_exactly(have_attributes(kind: :versions_drift, detail: "declared v1, found v1, v2"))
    end

    it "reports a manifest with no api when the service has documents" do
      swagger("v1")
      expect(problems({}))
        .to contain_exactly(have_attributes(kind: :versions_drift, detail: "declared none, found v1"))
    end

    it "finds none for a service with no documents and no api" do
      expect(problems({})).to be_empty
    end

    it "reports an openapi that the versions do not list" do
      swagger("v1")
      found = problems("openapi" => "/api-docs/v9/swagger.yaml", "versions" => [version("v1")])
      expect(found.map(&:kind)).to include(:openapi_not_listed)
    end

    it "reports a version listed twice" do
      swagger("v1")
      other = version("v1").merge("openapi" => "/api-docs/v1/other.yaml")
      found = problems("openapi" => "/api-docs/v1/swagger.yaml", "versions" => [version("v1"), other])
      expect(found).to include(have_attributes(kind: :duplicate_version, detail: "v1"))
    end
  end
end
