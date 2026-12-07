# frozen_string_literal: true

require_relative "../../graph/builder"
require_relative "../../../adapters/registry"
require_relative "../../../adapters/runtime/docker/docker_engine"
require_relative "../../runtime/registry"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Validates runtime availability from the platform graph.
        class Runtime
          SCOPE = "pipeline.doctor.checks.runtime"

          class << self
            # @return [Symbol]
            def id
              :runtime
            end

            # @return [Symbol]
            def section = :containers

            # @return [Finding]
            def call
              finding_for_runtime(platform_runtime_id)
            end

            private

            def finding_for_runtime(runtime_id)
              return missing_runtime_node_finding unless runtime_id

              probe = ::Aethor::Pipeline::Runtime::Registry.availability(runtime_id)
              return unknown_runtime_finding(runtime_id) unless probe
              return available_finding(runtime_id) if probe.available?

              unavailable_finding(probe)
            end

            def platform_runtime_id
              graph = ::Aethor::Pipeline::Graph::Builder.build_defaults
              graph.node("runtime:platform")&.payload&.implementation&.to_sym
            end

            def missing_runtime_node_finding
              Base.error(
                id,
                I18n.t("#{SCOPE}.missing_node"),
                I18n.t("#{SCOPE}.missing_node_resolution"),
              )
            end

            def unknown_runtime_finding(runtime_id)
              Base.error(
                id,
                I18n.t("#{SCOPE}.unknown", runtime_id:),
                I18n.t("#{SCOPE}.unknown_resolution", runtimes: Aethor::Adapters::Registry.ids(:runtime).join(" or ")),
              )
            end

            def available_finding(runtime_id)
              Base.ok(id, I18n.t("#{SCOPE}.ok", runtime_id:), note: runtime_id.to_s)
            end

            # An engine `aethor` can start is a repair of the fix; otherwise the user starts it.
            def unavailable_finding(probe)
              message = probe.message
              return Base.error(id, message, repairs: [:start_engine]) if startable?

              Base.error(id, message, probe.resolution)
            end

            def startable?
              ::Aethor::Adapters::Runtime::Docker::DockerEngine.consent_needed?
            end
          end
        end
      end
    end
  end
end
