# frozen_string_literal: true

require_relative "command_metadata"
require_relative "commands_path"
require_relative "entry"
require_relative "verb_names"

module Aethor
  module Cli
    class CommandLoader
      # Parent namespace class + relative filesystem path under +commands/+.
      Mount = Data.define(:namespace_class, :relative_path) do
        # @return [String]
        def directory
          File.join(CommandsPath.active, relative_path)
        end

        # @param name [String] command basename
        # @return [String]
        def path_for(name)
          File.join(directory, "#{name}.rb")
        end

        # Requires +name+'s file and returns its class under the namespace.
        #
        # @param name [String]
        # @return [Class]
        def require_class(name)
          require(path_for(name))
          namespace_class.const_get(VerbNames.camelize(name))
        end

        # {Aethor::Cli::Group}s expose children as root +aethor <verb>+ commands.
        #
        # @return [Boolean]
        def catalog_only?
          !namespace_class.register_subcommand?
        end

        # @return [String]
        def group
          namespace_class.namespace_key
        end

        # @param key [String]
        # @return [Boolean]
        def registered?(key)
          namespace_class.subcommand_classes.key?(key)
        end

        # Root entry for the command +name+ owned by this group.
        #
        # @param command_class [Class]
        # @param name [String]
        # @return [Entry]
        def root_entry(command_class, name)
          Entry.root(command_class, CommandSource.new(filepath: path_for(name), name:), group:)
        end

        # @param registration [Array] arguments for +Thor.register+
        # @param aliases [Hash{String => Symbol}] Thor +map+ entries
        # @return [void]
        def register(registration, aliases)
          namespace_class.register(*registration)
          namespace_class.map(aliases)
        end

        # Basenames of this directory's command files (empty when the directory is absent).
        #
        # @return [Array<String>]
        def child_names
          return [] unless File.directory?(directory)

          Dir.children(directory).sort.filter_map do |filename|
            File.basename(filename, ".rb") if filename.end_with?(".rb")
          end
        end

        # Registers a nested namespace and returns its mount.
        #
        # @param nested_class [Class]
        # @param key [String]
        # @return [Mount, nil] +nil+ when +key+ is already registered
        # @raise [TypeError] inside a group: group commands are typed alone
        #   (+aethor up+), so a second word belongs to a top-level namespace
        def nest(nested_class, key)
          reject_group_namespace(key) if catalog_only?
          return if registered?(key)

          namespace_class.register(nested_class, key, "#{key} SUBCOMMAND", nested_class.namespace_description)
          with(namespace_class: nested_class, relative_path: File.join(relative_path, key))
        end

        private

        def reject_group_namespace(key)
          raise TypeError,
            "#{path_for(key)} defines a namespace inside group #{group}; define it as a top-level namespace instead"
        end
      end
    end
  end
end
