# frozen_string_literal: true

require "pathname"

require_relative "../../extensions"
require_relative "../../extensions/stack_events"
require_relative "../graph/builder"
require_relative "../rendering/engine"
require_relative "discovery"
require_relative "errors"
require_relative "registry"
require_relative "render_inputs"
require_relative "render_plan"
require_relative "requests"

module Aethor
  module Pipeline
    module Runtime
      # Orchestrates artifact discovery, rendering, and runtime execution.
      class Engine
        class << self
          # @param action [Symbol]
          # @param services [Array<String>]
          # @param opts [Hash] {ExecuteOptions} keywords: +:artifact_path+, +:volumes+, +:plan+
          # @return [ExecuteResult]
          def execute_defaults(action:, services: [], **opts)
            options = ExecuteOptions.new(**opts)
            Aethor::Extensions::StackEvents.around(action, services, Aethor::Extensions.stack_listeners) do
              run_defaults(action, services, options)
            end
          end

          # Re-renders the default compose artifact (TLS provision included).
          #
          # @param artifact_path [String, Pathname, nil]
          # @param plan [RenderPlan]
          # @return [Array(Symbol, ArtifactRef)]
          def refresh_defaults(artifact_path: nil, plan: RenderPlan::AUTO)
            with_runtime { ComposeArtifact.refresh!(artifact_path:, plan:) }
          end

          # Runs +request+ against the resolved artifact (its +artifact_path+ may be +nil+).
          #
          # @param request [ExecRequest]
          # @return [ExecuteResult]
          def exec_request(request)
            runtime_id, artifact_ref = ensure_runtime(artifact_path: request.artifact_path)
            Registry.call(runtime_id, request.with(artifact_path: artifact_ref.path))
          end

          private

          # @param action [Symbol]
          # @param services [Array<String>]
          # @param options [ExecuteOptions]
          # @return [ExecuteResult]
          def run_defaults(action, services, options)
            runtime_id, artifact_ref = with_runtime { options.prepare(action, ComposeArtifact) }
            Registry.call(runtime_id, options.request(action:, services:, path: artifact_ref.path))
          end

          # @param artifact_path [String, Pathname, nil]
          # @return [Array(Symbol, ArtifactRef)]
          def ensure_runtime(artifact_path: nil)
            with_runtime { ComposeArtifact.ensure!(artifact_path:) }
          end

          # @yieldreturn [ArtifactRef]
          # @return [Array(Symbol, ArtifactRef)]
          def with_runtime
            graph = Graph::Builder.build_defaults
            [resolve_runtime_id(graph), yield]
          end

          # @param graph [Graph::Graph]
          # @return [Symbol]
          # @raise [RuntimeError]
          def resolve_runtime_id(graph)
            implementation = graph.node("runtime:platform")&.payload&.implementation
            raise RuntimeError, ["runtime node missing from platform graph"] unless implementation

            implementation.to_sym
          end
        end

        # Ensures or refreshes a compose artifact on disk.
        module ComposeArtifact
          module_function

          # @param artifact_path [String, Pathname, nil]
          # @param plan [RenderPlan]
          # @return [ArtifactRef]
          def ensure!(artifact_path: nil, plan: RenderPlan::AUTO)
            path = resolve_path(artifact_path)
            Discovery.find_compose_artifact(path) || render_and_resolve(path, plan)
          end

          # Always re-render so SoftStart / aethor up pick up newly cloned Dockerfile.dev apps.
          # @param artifact_path [String, Pathname, nil]
          # @param plan [RenderPlan]
          # @return [ArtifactRef]
          def refresh!(artifact_path: nil, plan: RenderPlan::AUTO)
            render_and_resolve(resolve_path(artifact_path), plan)
          end

          # @param artifact_path [String, Pathname, nil]
          # @return [String, Pathname]
          def resolve_path(artifact_path)
            case artifact_path
            when NilClass then Discovery.default_compose_path
            else artifact_path
            end
          end

          # @param path [String, Pathname]
          # @param plan [RenderPlan]
          # @return [ArtifactRef]
          def render_and_resolve(path, plan)
            artifact = Rendering::Engine.render_defaults(output: path, **plan.render_args)
            persist!(artifact)
            Discovery.resolve_compose_artifact(path: artifact.path)
          end

          # Writes the Compose file and, beside it, what it was made from ({RenderInputs}).
          #
          # @param artifact [Rendering::Artifact]
          # @return [void]
          def persist!(artifact)
            output_path = Pathname(artifact.path)
            output_path.dirname.mkpath
            output_path.write(artifact.content)
            RenderInputs.record(output_path)
          end
        end
      end
    end
  end
end
