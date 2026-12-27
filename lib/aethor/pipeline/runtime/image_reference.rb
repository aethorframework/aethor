# frozen_string_literal: true

module Aethor
  module Pipeline
    module Runtime
      # A container image reference split into registry host, repository and tag or digest.
      #
      # Follows the reference rules every OCI runtime applies: the first path component is a
      # registry host only when it holds a +.+ or +:+ or is +localhost+; otherwise the image lives
      # on the runtime's registry of unqualified names ({ImageRegistry}), where a one-component name may belong
      # to its library namespace. Without one, an unqualified name has no host.
      ImageReference = Data.define(:host, :repository, :reference) do
        # @return [String] manifest path on the registry's distribution API
        def manifest_path
          "/v2/#{repository}/manifests/#{reference}"
        end
      end

      # Parsing rules for {ImageReference}.
      class ImageReference
        DEFAULT_TAG = "latest"

        class << self
          # @param image [String] e.g. +app:1.0+, +ghcr.io/org/app@sha256:...+
          # @param registry [ImageRegistry, nil] the runtime's registry of unqualified names
          # @return [ImageReference]
          def parse(image, registry: nil)
            name, reference = split_reference(image)
            host, path = split_host(name, registry)
            repository = host && host == registry&.host ? in_library(path, registry.library) : path
            new(host:, repository:, reference:)
          end

          private

          def split_reference(image)
            return image.split("@", 2) if image.include?("@")

            name, separator, tag = image.rpartition(":")
            return [image, DEFAULT_TAG] if separator.empty? || tag.include?("/")

            [name, tag]
          end

          # A one-component name on the registry of unqualified names belongs to its library namespace.
          def in_library(path, library)
            return path if path.include?("/") || library.to_s.empty?

            "#{library}/#{path}"
          end

          def split_host(name, registry)
            first, separator, rest = name.partition("/")
            return [registry&.host, name] if separator.empty? || !registry_host?(first)

            [registry&.aliases&.include?(first) ? registry.host : first, rest]
          end

          def registry_host?(component)
            component == "localhost" || component.match?(/[.:]/)
          end
        end
      end
    end
  end
end
