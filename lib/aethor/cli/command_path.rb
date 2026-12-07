# frozen_string_literal: true

module Aethor
  module Cli
    # Resolves the namespace keys that prefix a command class's public CLI path.
    #
    # Namespace keys run from the outermost typed namespace to the innermost one.
    # {Group}s are not typed, so commands they own keep a bare path (+doctor+,
    # +up+, +tools install+).
    class CommandPath
      # @param command_class [Class] a {Command} subclass
      def initialize(command_class)
        @parts = command_class.name.split("::")
      end

      # @return [Array<String>]
      def namespace_segments
        @parts.each_index.filter_map { |index| namespace_key_at(index) }
      end

      private

      # @param index [Integer]
      # @return [String, nil]
      def namespace_key_at(index)
        command_class_at(index)&.path_namespace_key
      end

      def command_class_at(index)
        return if index.zero?

        Command.command_class_named(@parts[0..index].join("::"))
      end
    end
  end
end
