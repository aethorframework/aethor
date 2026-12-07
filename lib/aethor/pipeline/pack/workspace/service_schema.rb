# frozen_string_literal: true

require "dry/schema"

module Aethor
  module Pipeline
    module Pack
      module Workspace
        # Structural rules for the dynamic `services:` map (service key => repository metadata).
        #
        # dry-schema cannot declare map entries whose keys are arbitrary service names, so
        # {Contract} delegates each entry to the per-service schema below.
        module ServiceSchema
          ENTRY = Dry::Schema.define do
            config.validate_keys = true

            required(:repository).hash do
              required(:remote).filled(:string)
              optional(:branch).maybe(:string)
            end
            optional(:displayName).maybe(:string)
            optional(:description).maybe(:string)
            optional(:discovery).hash do
              optional(:register).maybe(:bool)
            end
          end

          MIN_SIZE_MESSAGE = "services size cannot be less than 1"
          PLACEHOLDER = true

          module_function

          # Swaps the dynamic map for a placeholder so the envelope's key validator ignores it;
          # the original map travels in the rule context instead.
          # @param input [Object] raw document
          # @param context [Hash] initial rule context
          # @return [Array(Object, Hash)] masked input and rule context
          def mask(input, context)
            return [input, context] unless input.is_a?(Hash) && input.key?(:services)

            [input.merge(services: PLACEHOLDER), context.merge(services: input[:services])]
          end

          # @param services [Object] raw `services:` value
          # @return [Array<String>] full-path messages (empty when structurally valid)
          def errors(services)
            return ["services must be a hash"] unless services.is_a?(Hash)
            return [MIN_SIZE_MESSAGE] if services.empty?

            services.flat_map { |name, entry| entry_errors(name, entry) }
          end

          # @param name [Symbol, String]
          # @param entry [Object]
          # @return [Array<String>]
          def entry_errors(name, entry)
            prefix = "services.#{name}"
            return ["#{prefix} must be a hash"] unless entry.is_a?(Hash)

            ENTRY.call(entry).errors.map { |error| "#{[prefix, *error.path].join(".")} #{error.text}" }
          end
        end
      end
    end
  end
end
