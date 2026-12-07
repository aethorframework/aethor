# frozen_string_literal: true

module Aethor
  module Pipeline
    module Runtime
      # A container image reference split into registry host, repository and tag or digest.
      #
      # Follows the reference rules every OCI runtime applies: the first path component is a
      # registry host only when it holds a +.+ or +:+ or is +localhost+; otherwise the image lives
      # on Docker Hub, where a one-component name belongs to +library/+.
      ImageReference = Data.define(:host, :repository, :reference) do
        # @return [String] manifest path on the registry's distribution API
        def manifest_path
          "/v2/#{repository}/manifests/#{reference}"
        end
      end

      # Parsing rules for {ImageReference}.
      class ImageReference
        HUB_HOST = "registry-1.docker.io"
        HUB_ALIASES = %w[docker.io index.docker.io].freeze
        DEFAULT_TAG = "latest"

        class << self
          # @param image [String] e.g. +app:1.0+, +ghcr.io/org/app@sha256:...+
          # @return [ImageReference]
          def parse(image)
            name, reference = split_reference(image)
            host, path = split_host(name)
            return new(host:, repository: path, reference:) unless host == HUB_HOST

            new(host:, repository: path.include?("/") ? path : "library/#{path}", reference:)
          end

          private

          def split_reference(image)
            return image.split("@", 2) if image.include?("@")

            name, separator, tag = image.rpartition(":")
            return [image, DEFAULT_TAG] if separator.empty? || tag.include?("/")

            [name, tag]
          end

          def split_host(name)
            first, separator, rest = name.partition("/")
            return [HUB_HOST, name] if separator.empty? || !registry_host?(first)

            [HUB_ALIASES.include?(first) ? HUB_HOST : first, rest]
          end

          def registry_host?(component)
            component == "localhost" || component.match?(/[.:]/)
          end
        end
      end
    end
  end
end
