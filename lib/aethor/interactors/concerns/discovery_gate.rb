# frozen_string_literal: true

require_relative "../../pipeline/resolution/engine"
require_relative "../../pipeline/rendering/workspace_apps/schema"

module Aethor
  module Interactors
    module Concerns
      # Shared environment `capabilities.discovery` + active discovery module gate for CLI interactors.
      module DiscoveryGate
        module_function

        # @return [Boolean]
        def enabled?
          definition = Pipeline::Resolution::Engine.resolve_defaults
          definition.capability_enabled?(:discovery) &&
            definition.modules.include?(Pipeline::Rendering::WorkspaceApps::Schema::Discovery.service_name)
        end
      end
    end
  end
end
