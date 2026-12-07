# frozen_string_literal: true

require_relative "../../../adapters/registry"
require_relative "errors"
require_relative "provider_adapter"
require_relative "schema"

module Aethor
  module Pipeline
    module Modules
      module Bindings
        # Catalog of provider adapter classes for pack bindings. Extensions add adapters
        # with +extension.adapters(:provider, klass)+.
        class Registry
          class << self
            # @return [Registry]
            def default
              DEFAULT
            end

            # @param adapter_class [Class]
            # @return [void]
            def register_provider(adapter_class)
              default.register_provider(adapter_class)
            end

            # @param provider_id [String, Symbol]
            # @return [Class]
            # @raise [AdapterError]
            def fetch_provider(provider_id)
              default.fetch_provider(provider_id)
            end
          end

          # @param providers [Hash{Symbol => Class}]
          def initialize(providers: {})
            @providers = providers
          end

          # @param adapter_class [Class]
          # @return [void]
          def register_provider(adapter_class)
            providers[adapter_class.provider_id.to_sym] = adapter_class
          end

          # @param provider_id [String, Symbol]
          # @return [Class]
          # @raise [AdapterError]
          def fetch_provider(provider_id)
            key = provider_id.to_sym
            providers[key] ||
              Aethor::Adapters::Registry.find(:providers, key) ||
              raise_unknown(provider_id)
          end

          private

          attr_reader :providers

          def raise_unknown(provider_id)
            raise AdapterError, [I18n.t("#{Schema::SCOPE}.registry.unknown_provider", provider: provider_id)]
          end
        end
      end
    end
  end
end

module Aethor
  module Pipeline
    module Modules
      module Bindings
        # Empty until an adapter is registered.
        Registry::DEFAULT = Registry.new
      end
    end
  end
end
