# frozen_string_literal: true

require_relative "../../extensions"
require_relative "../pack/schema"
require_relative "errors"
require_relative "execution_mode"
require_relative "local_target"

module Aethor
  module Pipeline
    module Reconcile
      # Factory for reconcile targets.
      #
      # * {LocalTarget}: +profile+ only (+configuration+ is always +local+)
      # * the target class of an extension kind, for configurations that kind owns
      module Target
        module_function

        # @param configuration [String, Symbol]
        # @param kind [Symbol, String, nil] extension kind owning a non-local configuration
        # @param selector [Hash] selectors for the target (+:profile+ for local; the kind defines the rest)
        # @return [#local_mode?]
        # @raise [ValidationError]
        def build(configuration:, kind: nil, **selector)
          name = configuration.to_s.strip
          raise ValidationError, ["configuration must be present"] if name.empty?
          return local_target(**selector) if ExecutionMode.local?(name)

          extension_target(name, kind, selector)
        end

        # @param profile [String, Symbol, nil]
        # @param instance [String, Symbol, nil]
        # @return [LocalTarget]
        # @raise [ValidationError]
        def local_target(profile: nil, instance: nil)
          raise ValidationError, ["local target rejects instance"] unless instance.to_s.strip.empty?

          LocalTarget.build(profile:)
        end
        module_function :local_target

        # @param name [String]
        # @param kind [Symbol, String, nil]
        # @param selector [Hash]
        # @return [#local_mode?]
        # @raise [ValidationError] when no installed kind provides the target
        def extension_target(name, kind, selector)
          found = Extensions.configuration_kind(kind) if kind
          raise ValidationError.unsupported_configuration(name) unless found

          found.target.build(configuration: name, **selector)
        end
        module_function :extension_target
      end
    end
  end
end
