# frozen_string_literal: true

require_relative "../../resolution/resource_limits"
require_relative "errors"
require_relative "schema"

module Aethor
  module Pipeline
    module Modules
      module Bindings
        # Default module sizing contract: free map filtered to memory/cpu (R3).
        class ModuleAdapter
          class << self
            # @param module_name [String]
            # @param sizing [Hash{Symbol => Object}]
            # @return [void]
            # @raise [AdapterError]
            def validate_sizing(module_name, sizing)
              unsupported = sizing.keys - Schema::SUPPORTED_SIZING_KEYS
              return if unsupported.empty?

              raise AdapterError, [
                I18n.t(
                  "#{Schema::SCOPE}.module_adapter.unsupported_sizing",
                  module_name:,
                  keys: unsupported.map(&:to_s).sort.join(", "),
                ),
              ]
            end

            # @param sizing [Hash{Symbol => Object}]
            # @return [Resolution::ResourceLimits]
            def to_resource_limits(sizing)
              Resolution::ResourceLimits.new(
                memory: sizing[:memory],
                cpu: sizing[:cpu],
              )
            end
          end
        end
      end
    end
  end
end
