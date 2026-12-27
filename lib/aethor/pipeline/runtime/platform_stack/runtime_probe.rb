# frozen_string_literal: true

require_relative "../../../adapters/registry"
require_relative "../../graph/builder"
require_relative "../../pack/errors"
require_relative "../../../workspace/binding/installation_errors"
require_relative "../../resolution/errors"
require_relative "../errors"
require_relative "../registry"

module Aethor
  module Pipeline
    module Runtime
      class PlatformStack
        # Answers which container runtime backs the platform stack and whether it is reachable.
        module RuntimeProbe
          class << self
            # @return [Boolean]
            def available?
              Aethor::Pipeline::Runtime::Registry.available?(runtime_id)
            rescue Aethor::Pipeline::Runtime::RuntimeError, Aethor::Pipeline::Resolution::ResolutionError
              false
            end

            # @return [Aethor::Pipeline::Runtime::AvailabilityResult, nil]
            def availability
              Aethor::Pipeline::Runtime::Registry.availability(runtime_id)
            rescue Aethor::Pipeline::Runtime::RuntimeError, Aethor::Pipeline::Resolution::ResolutionError
              nil
            end

            # The runtime adapter of the workspace, or the default one where there is no workspace to say.
            #
            # @return [Class]
            def adapter
              Aethor::Pipeline::Runtime::Registry.fetch(runtime_id) || default_adapter
            rescue Aethor::Pipeline::Runtime::RuntimeError,
              Aethor::Pipeline::Resolution::ResolutionError,
              Aethor::Pipeline::Pack::ValidationError,
              Aethor::Workspace::Binding::InstallationError
              default_adapter
            end

            # @return [#ensure_engine, #consent_needed?] the engine of that runtime ({HostHooks#engine})
            def engine
              adapter.engine
            end

            # @return [Class]
            def default_adapter
              Aethor::Adapters::Registry.default_adapter(:runtime)
            end

            # Probe message + resolution when the runtime is present but unhealthy.
            #
            # @return [Hash{Symbol => Object}, nil]
            def unavailable_guidance
              guidance_from_probe(availability)
            end

            # @return [String]
            def runtime_name
              runtime_id.to_s
            end

            # @return [Symbol]
            # @raise [Aethor::Pipeline::Runtime::RuntimeError]
            def runtime_id
              graph = Aethor::Pipeline::Graph::Builder.build_defaults
              implementation = graph.node("runtime:platform")&.payload&.implementation
              unless implementation
                raise Aethor::Pipeline::Runtime::RuntimeError, ["runtime node missing from platform graph"]
              end

              implementation.to_sym
            end

            # @yieldreturn [Symbol]
            # @return [Symbol] +:unavailable+ when the runtime is absent, else the block result
            def with_available_runtime
              return :unavailable unless available?

              yield
            rescue Aethor::Pipeline::Runtime::RuntimeError
              :unavailable
            end

            private

            def guidance_from_probe(probe)
              return unless probe.is_a?(Aethor::Pipeline::Runtime::AvailabilityResult)
              return if probe.available?

              compact_guidance(probe)
            end

            def compact_guidance(probe)
              message = probe.message.to_s
              return if message.empty?

              { message: message, resolution: Array(probe.resolution) }
            end
          end
        end
      end
    end
  end
end
