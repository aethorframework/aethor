# frozen_string_literal: true

require_relative "../discovery"
require_relative "../engine"
require_relative "../errors"

module Aethor
  module Pipeline
    module Runtime
      class PlatformStack
        # Soft-teardown of a compose artifact via {Aethor::Pipeline::Runtime::Engine}.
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
            return :unavailable unless Aethor::Pipeline::Runtime::PlatformStack.available?

            path = prepare_path
            return :skipped unless File.file?(path)

            run_purge(path)
          rescue Aethor::Pipeline::Runtime::RuntimeError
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
              Aethor::Pipeline::Runtime::Engine::ComposeArtifact.ensure!(
                artifact_path: path,
                plan: Aethor::Pipeline::Runtime::RenderPlan::WITHOUT_TLS,
              )
              path
            else
              path
            end
          rescue Aethor::Pipeline::Runtime::RuntimeError
            path
          end

          def run_purge(path)
            result = Aethor::Pipeline::Runtime::Engine.execute_defaults(
              action: :purge,
              artifact_path: path,
              volumes: remove_volumes ? :remove : :keep,
            )
            result.success ? :purged : :failed
          end

          def resolved_path
            case artifact_path
            when NilClass then Aethor::Pipeline::Runtime::Discovery.default_compose_path.to_s
            else artifact_path.to_s
            end
          end
        end
      end
    end
  end
end
