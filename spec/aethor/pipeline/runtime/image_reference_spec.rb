# frozen_string_literal: true

require "aethor/adapters/runtime/docker_hub"
require "aethor/pipeline/runtime/image_reference"

RSpec.describe Aethor::Pipeline::Runtime::ImageReference do
  def hub = Aethor::Adapters::Runtime::DockerHub::REGISTRY

  def parsed(image)
    described_class.parse(image, registry: hub).to_h
  end

  it "gives an unqualified name no host without a registry" do
    expect(described_class.parse("redis").host).to be_nil
  end

  it "puts an official image under library/ on Docker Hub" do
    expect(parsed("postgres:18.6"))
      .to eq(host: "registry-1.docker.io", repository: "library/postgres", reference: "18.6")
  end

  it "keeps a namespaced Docker Hub image as is" do
    expect(parsed("prom/prometheus:v3.16.0"))
      .to eq(host: "registry-1.docker.io", repository: "prom/prometheus", reference: "v3.16.0")
  end

  it "maps docker.io to the Docker Hub registry" do
    expect(parsed("docker.io/redis:8.8")).to include(host: "registry-1.docker.io", repository: "library/redis")
  end

  it "reads a registry host with a dot" do
    expect(parsed("ghcr.io/org/app:1.0")).to eq(host: "ghcr.io", repository: "org/app", reference: "1.0")
  end

  it "reads a registry host with a port without taking the port for a tag" do
    expect(parsed("registry.local:5000/team/app")).to eq(host: "registry.local:5000", repository: "team/app",
      reference: "latest")
  end

  it "reads localhost as a registry host" do
    expect(parsed("localhost/app:dev")).to include(host: "localhost", repository: "app")
  end

  it "uses latest when there is no tag" do
    expect(parsed("redis")).to include(reference: "latest")
  end

  it "reads a digest" do
    expect(parsed("redis@sha256:abc")).to include(repository: "library/redis", reference: "sha256:abc")
  end

  it "builds the distribution API manifest path" do
    expect(described_class.parse("redis:8.8", registry: hub).manifest_path).to eq("/v2/library/redis/manifests/8.8")
  end
end
