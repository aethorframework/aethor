# frozen_string_literal: true

require_relative "../product_root"
require_relative "../modules/bindings/errors"
require_relative "../pack/definition_adapter"
require_relative "../pack/errors"
require_relative "../pack/resolver"
require_relative "resolved_definition"
require_relative "errors"

module Aethor
  module Pipeline
    module Resolution
      # Resolves the product-root pack into a {ResolvedDefinition}.
      #
      # Always requires a pack via {ProductRoot.require_pack!}; there is no
      # legacy no-pack resolve path.
      class Engine
        class << self
          # @return [ResolvedDefinition]
          # @raise [ResolutionError]
          def resolve_defaults
            ensure_pack
            resolve_pack_defaults
          end

          # Resolves the active profile of the local configuration.
          #
          # @return [ResolvedDefinition]
          # @raise [ResolutionError]
          def resolve_pack_defaults
            Pack::DefinitionAdapter.to_definition(Pack::Resolver.resolve(ProductRoot.current))
          rescue Pack::ValidationError, Modules::Bindings::AdapterError => error
            raise ResolutionError, [error.message]
          end

          private

          def ensure_pack
            ProductRoot.require_pack!
          rescue Pack::ValidationError => error
            raise ResolutionError, [error.message]
          end
        end
      end
    end
  end
end
