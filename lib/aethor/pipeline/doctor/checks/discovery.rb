# frozen_string_literal: true

require_relative "../../runtime/platform_stack"
require_relative "../../resolution/engine"
require_relative "../schema"
require_relative "base"
require_relative "../../../adapters/registry"
require_relative "../../bound_adapters"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Validates discovery capability activation vs the active discovery module and runtime.
        class Discovery
          SCOPE = "pipeline.doctor.checks.discovery"
          # The discovery adapter, which names the module and the service.

          # Snapshot of discovery activation vs active stack wiring.
          Assessment = Data.define(:enabled, :service_active)

          class << self
            # @return [Class] the discovery adapter the workspace selected
            def adapter = ::Aethor::Pipeline::BoundAdapters.for(:discovery)

            # @return [Symbol]
            def id
              :discovery
            end

            # @return [Symbol]
            def section = :services

            # @return [Finding]
            def call
              finding_for(assess)
            end

            private

            # @return [Assessment]
            def assess
              definition = ::Aethor::Pipeline::Resolution::Engine.resolve_defaults
              Assessment.new(
                enabled: definition.capability_enabled?(:discovery),
                service_active: definition.modules.include?(adapter.module_name),
              )
            end

            # @param assessment [Assessment]
            # @return [Finding]
            def finding_for(assessment)
              error = configuration_error(assessment)
              return error if error
              return service_runtime_warning if runtime_warning?(assessment)

              Base.ok(id, ok_message(assessment))
            end

            # @param assessment [Assessment]
            # @return [Finding, nil]
            def configuration_error(assessment)
              return module_inactive_error if assessment.enabled && !assessment.service_active

              nil
            end

            # @param assessment [Assessment]
            # @return [Boolean]
            def runtime_warning?(assessment)
              assessment.enabled && assessment.service_active && service_unhealthy?
            end

            def module_inactive_error
              Base.error(
                id,
                I18n.t("#{SCOPE}.module_inactive", module: adapter.module_name),
                I18n.t("#{SCOPE}.module_inactive_resolution"),
              )
            end

            def service_runtime_warning
              service = adapter.module_name
              Base.warning(
                id,
                I18n.t("#{SCOPE}.service_not_running", service:),
                I18n.t("#{SCOPE}.service_not_running_resolution", service:),
              )
            end

            # @param assessment [Assessment]
            # @return [String]
            def ok_message(assessment)
              return I18n.t("#{SCOPE}.ok_enabled", tool: adapter.display_name) if assessment.enabled

              I18n.t("#{SCOPE}.ok_disabled")
            end

            # @return [Boolean]
            def service_unhealthy?
              return false unless ::Aethor::Pipeline::Runtime::PlatformStack.running?

              status = ::Aethor::Pipeline::Runtime::PlatformStack.status(service: adapter.module_name)
              return true unless status.is_a?(Array) && status.first == :ok

              !status.last.to_s.match?(::Aethor::Pipeline::Runtime::PlatformStack::UP_STATUS)
            end
          end
        end
      end
    end
  end
end
