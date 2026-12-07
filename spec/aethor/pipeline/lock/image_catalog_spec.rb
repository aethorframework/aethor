# frozen_string_literal: true

require "pathname"
require "tmpdir"
require "aethor/pipeline/lock/image_catalog"

RSpec.describe Aethor::Pipeline::Lock::ImageCatalog do
  let(:dir) { Dir.mktmpdir("image-catalog-") }
  let(:document) { ModuleDocumentFixture.new(dir, "sample") }

  def image(default, version)
    document.write_image(default)
    described_class.image_for(document, version:)
  end

  after do
    FileUtils.remove_entry(dir)
  end

  it "keeps the default image without a version" do
    expect(image("redis:8", nil)).to eq("redis:8")
  end

  it "replaces a bare tag with the version" do
    expect(image("redis", "8.8")).to eq("redis:8.8")
  end

  it "replaces a plain tag with the version" do
    expect(image("hashicorp/consul:1.22", "1.21")).to eq("hashicorp/consul:1.21")
  end

  it "keeps the v prefix of a v-tagged image" do
    expect(image("prom/prometheus:v3.0.0", "3.16.0")).to eq("prom/prometheus:v3.16.0")
  end

  it "does not double a v prefix the version already has" do
    expect(image("prom/prometheus:v3.0.0", "v3.16.0")).to eq("prom/prometheus:v3.16.0")
  end

  it "keeps a registry port in the repository" do
    expect(image("registry.local:5000/team/app:v1", "2.0")).to eq("registry.local:5000/team/app:v2.0")
  end
end
