# frozen_string_literal: true

require_relative "command_metadata"
require_relative "verb_names"

module Aethor
  module Cli
    class CommandLoader
      # Command metadata discovered from `lib/aethor/cli/commands`.
      #
      # +group+ names the {Aethor::Cli::Group} that owns a root command (its help section).
      Entry = Data.define(:command_class, :name, :usage, :description, :namespace, :group) do
        class << self
          # @param command_class [Class] a {Aethor::Cli::Namespace} subclass
          # @return [Entry]
          def namespace(command_class)
            new(command_class:, group: nil, **command_class.catalog_attributes)
          end

          # @param command_class [Class] a root command class
          # @param source [CommandSource]
          # @param group [String] owning group key
          # @return [Entry]
          def root(command_class, source, group:)
            usage, description = CommandMetadata.call(command_class, source)
            new(
              command_class:,
              name: VerbNames.public_verb_name(source.name),
              usage:,
              description:,
              namespace: false,
              group:,
            )
          end
        end
      end
    end
  end
end
