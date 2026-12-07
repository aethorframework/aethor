# frozen_string_literal: true

require_relative "../../../pipeline/runtime/discovery"
require_relative "../../../pipeline/runtime/engine"
require_relative "../../../pipeline/runtime/errors"
require_relative "../docker"

module Aethor
  module Adapters
    module Runtime
      class Docker
        # Soft-teardown of a compose artifact via {Pipeline::Runtime::Engine}.
        #
        # For the default platform compose path, materializes a missing file
        # (re-render) so orphan containers can still be removed. Explicit paths skip
        # when absent. Returns status symbols only; callers own terminal output.
        class ComposePurge
          class << self
            # @param remove_volumes [Boolean]
            # @param artifact_path [String, Pathname, nil]
            # @return [Symbol] +:purged+, +:skipped+, +:failed+, or +:unavailable+
            def call(remove_volumes:, artifact_path: nil)
              new(remove_volumes:, artifact_path:).call
            end
          end

          # @param remove_volumes [Boolean]
          # @param artifact_path [String, Pathname, nil]
          def initialize(remove_volumes:, artifact_path:)
            @remove_volumes = remove_volumes
            @artifact_path = artifact_path
          end

          # @return [Symbol]
          def call
            return :unavailable unless Pipeline::Runtime::PlatformStack.available?

            path = prepare_path
            return :skipped unless File.file?(path)

            run_purge(path)
          rescue Pipeline::Runtime::RuntimeError
            :unavailable
          end

          private

          attr_reader :remove_volumes, :artifact_path

          def prepare_path
            path = resolved_path
            return path if File.file?(path)

            materialize_default(path)
          end

          def materialize_default(path)
            case artifact_path
            when NilClass
              Pipeline::Runtime::Engine::ComposeArtifact.ensure!(
                artifact_path: path,
                plan: Pipeline::Runtime::RenderPlan::WITHOUT_TLS,
              )
              path
            else
              path
            end
          rescue Pipeline::Runtime::RuntimeError
            path
          end

          def run_purge(path)
            result = Pipeline::Runtime::Engine.execute_defaults(
              action: :purge,
              artifact_path: path,
              volumes: remove_volumes ? :remove : :keep,
            )
            result.success ? :purged : :failed
          end

          def resolved_path
            case artifact_path
            when NilClass then Pipeline::Runtime::Discovery.default_compose_path.to_s
            else artifact_path.to_s
            end
          end
        end
      end
    end
  end
end
