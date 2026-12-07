# frozen_string_literal: true

require "pathname"

require_relative "artifact_ref"
require_relative "errors"
require_relative "schema"
require_relative "../rendering/schema"

module Aethor
  module Pipeline
    module Runtime
      # Discovers rendered platform artifacts on disk.
      class Discovery
        class << self
          # @return [Pathname]
          def default_compose_path
            Pathname(Rendering::Schema.output_dir).join(Rendering::Schema::DEFAULT_COMPOSE_FILENAME)
          end

          # @param path [String, Pathname, nil]
          # @return [ArtifactRef, nil]
          def find_compose_artifact(path = default_compose_path)
            artifact_path = Pathname(path)
            return unless artifact_path.file?

            ArtifactRef.new(kind: Schema::ARTIFACT_DOCKER_COMPOSE, path: artifact_path.to_s)
          end

          # @param path [String, Pathname, nil]
          # @return [ArtifactRef]
          # @raise [RuntimeError]
          def resolve_compose_artifact(path: default_compose_path)
            artifact = find_compose_artifact(path)
            return artifact if artifact

            raise RuntimeError, ["compose artifact not found at #{Pathname(path)}"]
          end
        end
      end
    end
  end
end
