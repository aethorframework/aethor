# frozen_string_literal: true

require_relative "command_metadata"
require_relative "mount"
require_relative "verb_names"

module Aethor
  module Cli
    class CommandLoader
      # Path + public/register names for mounting a namespace verb.
      VerbSource = Data.define(:filepath, :verb, :register_as) do
        # @return [CommandSource]
        def command_source
          CommandSource.new(filepath:, name: verb)
        end

        # Arguments for {Mount#register}.
        #
        # @param verb_class [Class]
        # @return [Array(Array, Hash)] +Thor.register+ arguments and Thor +map+ entries
        def registration(verb_class)
          [[verb_class, register_as, *CommandMetadata.call(verb_class, command_source)], aliases]
        end

        # Filename alias plus optional hyphenated public name (never +register_as+ itself).
        #
        # @return [Hash{String => Symbol}] Thor +map+ entries
        def aliases
          target = register_as.to_sym
          ([verb, VerbNames.public_verb_name(register_as)] - [register_as]).uniq.to_h { |name| [name, target] }
        end
      end

      # Mounts one verb class on its parent namespace, with public-name aliases.
      class VerbRegistrar
        # @param mount [Mount]
        def initialize(mount)
          @mount = mount
        end

        # @param verb [String] command basename
        # @return [void]
        def call(verb)
          register_as = VerbNames.thor_register_name(verb)
          return if @mount.registered?(register_as)

          mount_verb(VerbSource.new(filepath: @mount.path_for(verb), verb:, register_as:))
        end

        private

        def mount_verb(source)
          verb_class = @mount.require_class(source.verb)
          return unless verb_class.available?

          @mount.register(*source.registration(verb_class))
        end
      end
    end
  end
end
