# frozen_string_literal: true

require "yaml"

module Aethor
  module Pipeline
    module Lock
      # Resolves container image references from module compose assets.
      class ImageCatalog
        class << self
          # @param document [Modules::Document]
          # @param version [String, nil]
          # @return [String, nil]
          def image_for(document, version: nil)
            new(document, version:).image
          end
        end

        # @param document [Modules::Document]
        # @param version [String, nil]
        def initialize(document, version: nil)
          @document = document
          @version = version
        end

        # @return [String, nil]
        def image
          tagged(compose_image)
        end

        private

        attr_reader :document, :version

        # @return [String, nil] the module's service image from its compose asset
        def compose_image
          services = compose_services
          return unless services.is_a?(Hash)

          service = services[module_name] || services[module_name.to_sym]
          service["image"] || service[:image] if service.is_a?(Hash)
        end

        # @return [Hash, nil] the +services+ section of the module's compose asset
        def compose_services
          compose_path = document.compose_path
          return unless compose_path&.file?

          YAML.safe_load_file(compose_path, permitted_classes: [], aliases: true)&.fetch("services", nil)
        end

        # @return [String]
        def module_name
          document.metadata.name
        end

        # Replaces the tag of the module's default image with the configured version, keeping
        # the image's tag convention: when the default tag is +v+-prefixed (+org/metrics:v3.0.0+),
        # a bare version (+3.16.0+) becomes +v3.16.0+.
        #
        # @param raw [String, nil]
        # @return [String, nil]
        def tagged(raw)
          return raw unless raw && version

          repository, default_tag = raw.match(%r{\A(.+?)(?::([^:/]+))?\z}).captures
          "#{repository}:#{tag_for(default_tag)}"
        end

        # @param default_tag [String, nil]
        # @return [String]
        def tag_for(default_tag)
          v_prefixed = default_tag.to_s.match?(/\Av\d/) && version.match?(/\A\d/)
          v_prefixed ? "v#{version}" : version
        end
      end
    end
  end
end
