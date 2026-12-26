# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/discovery_gate"
require_relative "../../../adapters/registry"
require_relative "../../../pipeline/runtime/platform_stack"
require_relative "../../../pipeline/rendering/workspace_apps/schema"
require_relative "../../../pipeline/bound_adapters"

module Aethor
  module Interactors
    module Steps
      module Stack
        # Lists the services registered with the discovery service for `aethor status -v` (read from
        # the host).
        #
        # Missing compose artifact warns and succeeds. Unavailable runtime or an unreadable catalog
        # (when discovery is enabled) fails. Feature off warns and succeeds.
        class Discover < ::Aethor::Interactors::Base
          SCOPE = "interactors.steps.stack.discover"
          SHARED_SCOPE = "interactors.concerns.compose_artifact"
          TABLE_HEADER = %w[SERVICE ID ADDRESS PORT STATUS].freeze

          # Table row for one catalog entry.
          module CatalogRow
            module_function

            # @param entry [#service, #instance_id, #address, #port, #status]
            # @return [Array<String>]
            def for(entry)
              [entry.service, entry.instance_id, entry.address, entry.port.to_s, entry.status]
            end
          end
          private_constant :CatalogRow

          SYMBOL_HANDLERS = {
            unavailable: :fail_unavailable,
            missing: :announce_missing,
            failed: :fail_status,
          }.freeze

          def call
            return announce_disabled unless Interactors::Concerns::DiscoveryGate.enabled?

            outcome = Pipeline::Runtime::PlatformStack.status(
              service: Pipeline::Rendering::WorkspaceApps::Schema::Discovery.service_name,
            )
            return handle_gate(outcome) unless outcome.is_a?(Array)

            render_catalog
          end

          private

          def handle_gate(outcome)
            __send__(SYMBOL_HANDLERS.fetch(outcome, :fail_status))
          end

          def render_catalog
            entries = discovery.entries
            say_status(:ok, translate(:header), :green)
            print_entries(entries)
          rescue discovery::UnavailableError
            fail_unreachable
          end

          def discovery = @discovery ||= Pipeline::BoundAdapters.for(:discovery)

          # Every string names the discovery tool, its module and its address.
          def translate(key, **)
            super(
              key,
              tool: discovery.display_name,
              module: discovery.module_name,
              address: discovery.host_address, **,
            )
          end

          # @param entries [Array<#service>]
          def print_entries(entries)
            return say(translate(:empty)) if entries.empty?

            print_table([TABLE_HEADER] + entries.map { |entry| CatalogRow.for(entry) })
          end

          def announce_disabled
            say_status(:warn, translate(:disabled), :yellow)
            say_status(:warn, translate(:disabled_resolution), :yellow)
          end

          def announce_missing
            say_status(:warn, translate(:missing), :yellow)
          end

          def fail_unavailable
            name = Pipeline::Runtime::PlatformStack.runtime_name
            say_status(:error, translate(:required, name: name), :red)
            say_status(:warn, I18n.t("#{SHARED_SCOPE}.doctor_hint"), :yellow)
            fail_reported(I18n.t("#{SHARED_SCOPE}.unavailable", name: name))
          end

          def fail_status
            say_status(:error, translate(:failed), :red)
            fail_reported(translate(:fail_error))
          end

          def fail_unreachable
            say_status(:error, translate(:unreachable), :red)
            say_status(:warn, translate(:unreachable_resolution), :yellow)
            fail_reported(translate(:fail_unreachable))
          end
        end
      end
    end
  end
end
