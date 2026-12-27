# frozen_string_literal: true

require "aethor/adapters/runtime/docker_hub"

RSpec.describe Aethor::Adapters::Runtime::DockerHub do
  describe "::REGISTRY" do
    subject(:registry) { described_class::REGISTRY }

    it "pulls unqualified names from Docker Hub's library" do
      expect(registry).to have_attributes(host: "registry-1.docker.io", library: "library")
    end

    it "knows Docker Hub's other names" do
      expect(registry.aliases).to eq(%w[docker.io index.docker.io])
    end

    it "asks for Docker's and OCI's manifest types" do
      expect(registry.manifest_types).to include("application/vnd.oci.image.index.v1+json")
    end
  end
end
