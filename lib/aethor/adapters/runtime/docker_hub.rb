# frozen_string_literal: true

require_relative "../../pipeline/runtime/image_registry"

module Aethor
  module Adapters
    module Runtime
      # Docker Hub, where Docker and Podman pull an image whose name has no registry: +app+ is
      # +registry-1.docker.io/library/app+. A registry that follows the distribution spec answers in Docker's manifest
      # types and in OCI's.
      module DockerHub
        REGISTRY = Pipeline::Runtime::ImageRegistry.new(
          host: "registry-1.docker.io",
          aliases: %w[docker.io index.docker.io].freeze,
          library: "library",
          manifest_types: %w[
            application/vnd.docker.distribution.manifest.list.v2+json
            application/vnd.docker.distribution.manifest.v2+json
            application/vnd.oci.image.index.v1+json
            application/vnd.oci.image.manifest.v1+json
          ].freeze,
        )
      end
    end
  end
end
