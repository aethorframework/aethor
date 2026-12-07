# frozen_string_literal: true

require_relative "../modules/registry"
require_relative "../resolution/engine"
require_relative "comparator"
require_relative "errors"
require_relative "generator"
require_relative "parser"
require_relative "validator"
require_relative "writer"

module Aethor
  module Pipeline
    module Lock
      # Orchestrates aethor.lock generation, verification, and upgrades.
      class Engine
        # Lazy defaults for generation inputs omitted (or +nil+) by callers.
        DEFAULT_INPUTS = {
          definition: -> { Resolution::Engine.resolve_defaults },
          registry: -> { Modules::Registry.load },
        }.freeze

        # Shared generation inputs for lock engine operations.
        Context = Data.define(:definition, :registry) do
          # @param inputs [Hash] optional +:definition+ ({Resolution::ResolvedDefinition}) and
          #   +:registry+ ({Modules::Registry}); defaults are resolved when omitted or +nil+
          def initialize(**inputs)
            super(**DEFAULT_INPUTS.to_h { |key, resolver| [key, inputs[key] || resolver.call] })
          end
        end

        class << self
          # @param inputs [Hash] +:definition+ and +:registry+ (see {Context})
          # @return [Document]
          def generate(**inputs)
            context = Context.new(**inputs)
            Generator.generate(definition: context.definition, registry: context.registry)
          end

          # @param document [Document]
          # @param path [String, nil]
          # @return [String]
          def write(document, path: Schema.path)
            Writer.write(document, path:)
          end

          # @param path [String, nil]
          # @param inputs [Hash] +:definition+ and +:registry+ (see {Context})
          # @return [Document]
          def upgrade(path: Schema.path, **inputs)
            document = generate(**inputs)
            write(document, path:)
            document
          end

          # @param lock [Document]
          # @param inputs [Hash] +:definition+ and +:registry+ (see {Context})
          # @return [void]
          # @raise [DriftError]
          def verify(lock:, **inputs)
            errors = Comparator.drift(locked: lock, current: generate(**inputs))
            return if errors.empty?

            raise DriftError, errors
          end
        end
      end
    end
  end
end
