# frozen_string_literal: true

require_relative "../../adapters/registry"
require_relative "adapter"
require_relative "errors"
require_relative "requests"

module Aethor
  module Pipeline
    module Runtime
      # Catalog of runtime adapter classes plus a thin compose invoker facade.
      class Registry
        class << self
          # @return [Registry]
          def default
            DEFAULT
          end

          # @param adapter_class [Class]
          # @return [void]
          def register(adapter_class)
            default.register(adapter_class)
          end

          # @param runtime_id [Symbol]
          # @return [Class, nil]
          def fetch(runtime_id)
            default.fetch(runtime_id)
          end

          # @param runtime_id [Symbol]
          # @return [Boolean]
          def available?(runtime_id)
            fetch(runtime_id)&.available? == true
          end

          # @param runtime_id [Symbol]
          # @return [AvailabilityResult, nil]
          def availability(runtime_id)
            fetch(runtime_id)&.availability
          end

          # @param runtime_id [Symbol]
          # @param request [ExecuteRequest, StatusRequest, LogsRequest, ExecRequest]
          # @return [Object]
          def call(runtime_id, request)
            default.call(runtime_id, request)
          end
        end

        # Dispatches compose operations through registered adapters.
        class Invoker
          # @param registry [Registry]
          def initialize(registry)
            @registry = registry
          end

          # @param runtime_id [Symbol]
          # @param request [ExecuteRequest, StatusRequest, LogsRequest, ExecRequest]
          # @return [Object]
          def call(runtime_id, request)
            request.dispatch(fetch_adapter(runtime_id))
          end

          private

          attr_reader :registry

          def fetch_adapter(runtime_id)
            adapter_class = registry.fetch(runtime_id)
            raise RuntimeError, ["unknown runtime #{runtime_id}"] unless adapter_class

            adapter_class
          end
        end

        # @param adapters [Hash{Symbol => Class}]
        def initialize(adapters = {})
          @adapters = adapters
          @invoker = Invoker.new(self)
        end

        attr_reader :invoker

        # @param adapter_class [Class]
        # @return [void]
        def register(adapter_class)
          adapters[adapter_class.runtime_id] = adapter_class
        end

        # @param runtime_id [Symbol]
        # @return [Class, nil]
        def fetch(runtime_id)
          adapters[runtime_id.to_sym]
        end

        # @param runtime_id [Symbol]
        # @param request [ExecuteRequest, StatusRequest, LogsRequest, ExecRequest]
        # @return [Object]
        def call(runtime_id, request)
          invoker.call(runtime_id, request)
        end

        private

        attr_reader :adapters
      end

      Registry::DEFAULT = Registry.new.tap do |registry|
        Aethor::Adapters::Registry.all(:runtime).each { |adapter| registry.register(adapter) }
      end
    end
  end
end
