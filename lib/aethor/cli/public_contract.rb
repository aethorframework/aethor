# frozen_string_literal: true

require_relative "command_loader"
require_relative "namespace"

module Aethor
  module Cli
    # Public command catalog: the help sections and the typed namespaces argv parsing must know.
    #
    # Sections are {Group}s (their commands mount at the root and are typed
    # alone) followed by the typed namespaces extensions add at the root.
    module PublicContract
      GROUP_ORDER = %w[workspace local app root].freeze

      # Reading order inside a group; commands not listed follow alphabetically.
      DISPLAY_ORDER = {
        "app" => %w[shell exec test debug],
        "local" => %w[up down restart status logs rebuild profile plan],
        "root" => %w[doctor help self-update implode],
        "workspace" => %w[init add remove sync migrate],
      }.freeze

      class << self
        # @return [Array<String>] groups in {GROUP_ORDER}, then other groups, then typed namespaces
        def section_keys
          groups = group_entries.map(&:name)
          ordered = GROUP_ORDER.select { |key| groups.include?(key) }
          ordered + (groups - ordered).sort + typed_namespace_keys.sort
        end

        # @param key [String] section key
        # @return [Class, nil] the {Group} or {Namespace} class titling the section
        def section_class(key)
          section_entries.find { |entry| entry.name == key }&.command_class
        end

        # @param key [String] section key
        # @return [Array<String>] public command paths listed in the section
        def paths_for(key)
          command_class = section_class(key)
          return [] unless command_class
          return leaf_paths(command_class, [key]) if command_class.register_subcommand?

          group_paths(key)
        end

        # Namespaces typed as the first argv token (extension namespaces).
        #
        # @return [Array<String>]
        def typed_namespace_keys
          typed_namespace_entries.map(&:name)
        end

        # @param key [String] typed namespace key
        # @return [Array<String>] public paths of its leaf commands
        def namespace_paths(key)
          typed_namespace_keys.include?(key) ? paths_for(key) : []
        end

        private

        def entries
          CommandLoader.load
        end

        def section_entries
          entries.select(&:namespace)
        end

        def group_entries
          section_entries.reject { |entry| entry.command_class.register_subcommand? }
        end

        def typed_namespace_entries
          section_entries.select { |entry| entry.command_class.register_subcommand? }
        end

        def group_paths(key)
          owned = entries.reject(&:namespace).select { |entry| entry.group == key }
          ordered_entries(owned, DISPLAY_ORDER.fetch(key, [])).map(&:name)
        end

        # Listed names first, in +order+; the rest alphabetically.
        def ordered_entries(owned, order)
          unlisted = order.size
          owned.sort_by do |entry|
            name = entry.name
            [order.index(name) || unlisted, name]
          end
        end

        def leaf_paths(namespace_class, prefix)
          namespace_class
            .subcommand_classes
            .flat_map do |register_as, child|
              child_paths(child, prefix + [CommandLoader.public_verb_name(register_as)])
            end
            .sort
        end

        def child_paths(child, tokens)
          namespace_class?(child) ? leaf_paths(child, tokens) : [tokens.join(" ")]
        end

        def namespace_class?(command_class)
          command_class.is_a?(Class) && command_class < Namespace
        end
      end
    end
  end
end
