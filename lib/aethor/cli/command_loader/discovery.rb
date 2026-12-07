# frozen_string_literal: true

require_relative "command_metadata"
require_relative "entry"
require_relative "commands_path"
require_relative "mount"
require_relative "verb_names"
require_relative "verb_registrar"

module Aethor
  module Cli
    class CommandLoader
      # Walks the commands tree, mounting verbs on typed namespaces and collecting
      # the root commands that {Group}s own.
      class Discovery
        def initialize
          @roots = []
        end

        # @return [Array<CommandLoader::Entry>] namespaces and groups by name, then root commands by name
        def call
          namespaces = CommandsPath.roots.flat_map { |root| namespaces_under(root) }
          namespaces.sort_by(&:name) + @roots.sort_by(&:name)
        end

        private

        # The first directory holding a namespace file owns that namespace.
        def namespaces_under(root)
          CommandsPath.with(root) do
            Dir.children(root).sort.filter_map { |filename| load_top_level(filename) }
          end
        end

        def load_top_level(filename)
          return unless filename.end_with?(".rb")

          load_namespace(File.basename(filename, ".rb"))
        end

        def load_namespace(name)
          active = CommandsPath.active
          return unless CommandsPath.root_for(name) == active

          filepath = File.join(active, "#{name}.rb")
          require(filepath)
          build_namespace_entry(CommandSource.new(filepath:, name:))
        end

        def build_namespace_entry(source)
          name = source.name
          command_class = Commands.const_get(VerbNames.camelize(name))
          unless command_class < Namespace
            raise TypeError,
              "#{source.filepath} must define a Namespace or Group (root commands belong in a group directory)"
          end

          namespace_entry(command_class, name)
        end

        def namespace_entry(command_class, relative_path)
          load_children(Mount.new(namespace_class: command_class, relative_path:))
          Entry.namespace(command_class)
        end

        def load_children(mount)
          mount.child_names.each { |name| register_child(mount, name) }
        end

        def register_child(mount, name)
          child_class = mount.require_class(name)
          return mount_nested(mount, child_class, name) if child_class < Namespace
          return append_root_command(mount, child_class, name) if mount.catalog_only?

          VerbRegistrar.new(mount).call(name)
        end

        def append_root_command(mount, command_class, name)
          return unless command_class.available?

          @roots << mount.root_entry(command_class, name)
        end

        def mount_nested(mount, nested_class, key)
          nested = mount.nest(nested_class, key)
          load_children(nested) if nested
        end
      end
    end
  end
end
