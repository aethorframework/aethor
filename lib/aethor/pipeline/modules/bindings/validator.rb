# frozen_string_literal: true

require_relative "../../pack/schema"
require_relative "errors"
require_relative "module_adapter"
require_relative "registry"

module Aethor
  module Pipeline
    module Modules
      module Bindings
        # Ensures every pack capability leaf has a registered adapter.
        class Validator
          class << self
            # @param resolved [Pack::Resolved]
            # @param registry [Registry]
            # @return [void]
            # @raise [AdapterError]
            def validate(resolved, registry: Registry.default)
              new(resolved, registry:).validate
            end
          end

          # @param resolved [Pack::Resolved]
          # @param registry [Registry]
          def initialize(resolved, registry: Registry.default)
            @resolved = resolved
            @registry = registry
          end

          # @return [void]
          # @raise [AdapterError]
          def validate
            errors = resolved.capabilities.flat_map { |capability| errors_for(capability) }
            raise AdapterError, errors unless errors.empty?
          end

          private

          attr_reader :resolved, :registry

          def errors_for(capability)
            CapabilityCheck.new(capability, registry).errors
          end

          # Adapter checks for one pack capability leaf.
          class CapabilityCheck
            # @param capability [Pack::Capability]
            # @param registry [Registry]
            def initialize(capability, registry)
              @capability = capability
              @registry = registry
            end

            # @return [Array<String>]
            def errors
              return [] if placeholder?

              provider_errors + sizing_errors
            end

            private

            attr_reader :capability, :registry

            def placeholder?
              [capability.module_name, capability.provider_name].any? do |value|
                Pack::Schema.placeholder?(value) if value
              end
            end

            def provider_errors
              name = capability.provider_name.to_s
              return [] if name.empty?

              AdapterError.messages_from { registry.fetch_provider(name).validate(capability) }
            end

            def sizing_errors
              module_name = capability.module_name.to_s
              sizing = capability.sizing
              return [] if module_name.empty? || sizing.empty?

              AdapterError.messages_from { ModuleAdapter.validate_sizing(module_name, sizing) }
            end
          end
        end
      end
    end
  end
end
