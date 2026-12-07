# frozen_string_literal: true

require_relative "verb_names"

module Aethor
  module Cli
    class CommandLoader
      # File path + command basename for root/desc metadata.
      CommandSource = Data.define(:filepath, :name)

      # Usage and description for a command class, from Thor or the source +desc+ line.
      module CommandMetadata
        class << self
          # @param command_class [Class]
          # @param source [CommandSource]
          # @return [Array(String, String)] usage and description
          def call(command_class, source)
            task = resolve_task(command_class, source.name)
            return [task.usage, task.description] if task

            parse_desc_from_source(source)
          end

          private

          # Thor indexes commands by String name; prefer the Thor-safe register
          # name (e.g. +open_shell+ for +shell+) then the public verb.
          #
          # @param command_class [Class]
          # @param name [String]
          # @return [Thor::Command, nil]
          def resolve_task(command_class, name)
            commands = command_class.all_commands
            commands[VerbNames.thor_register_name(name)] || commands[name]
          end

          def parse_desc_from_source(source)
            filepath = source.filepath
            name = source.name
            match = File.read(filepath).match(/desc\s+"(#{Regexp.escape(name)}[^"]*)",\s*"([^"]+)"/)
            return [match[1], match[2]] if match

            raise(KeyError, "missing desc for #{name} in #{filepath}")
          end
        end
      end
    end
  end
end
