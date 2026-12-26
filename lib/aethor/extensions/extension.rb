# frozen_string_literal: true

require_relative "../adapters/hooks"
require_relative "../adapters/registry"
require_relative "configuration_kind"
require_relative "contributions"
require_relative "errors"
require_relative "pack_files"
require_relative "target"
require_relative "workspace_section"
require_relative "policies"

module Aethor
  module Extensions
    # What one extension contributes. Built by the block passed to {Extensions.register}.
    class Extension
      include Contributions

      # The kinds of adapter an extension may add, as {Aethor::Adapters::Registry} names them.
      ADAPTER_KINDS = Aethor::Adapters::Registry.extension_kinds.freeze
      # What Docker accepts as the name of a network.
      NETWORK_NAME = /\A[a-zA-Z0-9][a-zA-Z0-9_.-]*\z/

      # @return [String]
      attr_reader :name

      # @return [Hash{Symbol => Boolean}] policy overrides
      attr_reader :policies

      # @param name [String]
      def initialize(name)
        @name = name
        @lists = Hash.new { |hash, key| hash[key] = [] }
        @policies = {}
      end

      # Adds a directory of command files laid out as +<namespace>/<verb>.rb+.
      #
      # @param directory [String]
      # @return [void]
      def commands_path(directory)
        commands_paths << File.expand_path(directory)
      end

      # Adds doctor checks, run after the built-in ones.
      #
      # @param classes [Array<Class>]
      # @return [void]
      def doctor_checks(*classes)
        doctor_check_classes.concat(classes)
      end

      # Adds locale file globs to the I18n load path.
      #
      # @param globs [Array<String>]
      # @return [void]
      def locales(*globs)
        locale_globs.concat(globs)
      end

      # Declares gems that +aethor self-update+ updates before aethor itself.
      #
      # @param gem_names [Array<String>]
      # @return [void]
      # @raise [Error] when a name is blank
      def packages(*gem_names)
        names = gem_names.map { |name| name.to_s.strip }
        raise Error, "package names must not be blank" if names.any?(&:empty?)

        package_names.concat(names)
      end

      # Declares YAML files of +.aethor/+ that the extension reads and validates itself. Aethor does not read
      # them; it only stops reporting them as unsupported configurations.
      #
      # @param names [Array<String>] file names such as +api.yml+
      # @return [void]
      # @raise [Error] when a name is not valid or is one aethor owns
      def pack_files(*names)
        pack_file_names.concat(PackFiles.validate(names))
      end

      # Declares a top-level section of +.aethor/workspace.yml+ that the extension owns: aethor accepts the key
      # and reports the problems the contract finds in it, as problems of the file; it never reads the section.
      #
      # @param name [Symbol, String] the key, such as +docs+
      # @param contract [#errors] answers +errors(value)+ with an array of messages
      # @return [void]
      # @raise [Error] when the name is not valid or is one aethor owns, or the contract does not answer +errors+
      def workspace_section(name, contract)
        workspace_sections << WorkspaceSection.new(name:, contract:)
      end

      # Declares a provider of static sites: a directory of files that aethor serves in the stack at its own
      # subdomain. When the stack is rendered, aethor asks the provider for its sites; one whose directory
      # does not exist is left out.
      #
      # @param provider [#entries] answers +entries(product_root:)+ with an array of {StaticSite}
      # @return [void]
      # @raise [Error] when the provider does not answer +entries+
      def static_sites(provider)
        raise Error, "static site provider must respond to entries" unless provider.public_methods.include?(:entries)

        static_site_providers << provider
      end

      # Declares a target of +aethor status+ and +aethor rebuild+ besides the stack's services (see {Target}).
      #
      # @param target [#name, #report]
      # @return [void]
      # @raise [Error] when the target is not valid
      def target(target)
        target_list << Target.validate(target)
      end

      # Declares Docker networks, made outside the workspace, that the workspace's ingress joins, so that an
      # entry the extension runs in front of the stacks reaches it there (see {Pipeline::Networking::IngressNetworks}).
      #
      # @param names [Array<String>]
      # @return [void]
      # @raise [Error] when a name is not a Docker network name
      def ingress_networks(*names)
        invalid = names.reject { |name| name.is_a?(String) && name.match?(NETWORK_NAME) }
        raise Error, "invalid ingress network names: #{invalid.join(", ")}" unless invalid.empty?

        ingress_network_names.concat(names)
      end

      # Declares a listener of the workspace's stack: aethor calls its +starting(event)+ before an action that
      # starts containers, its +started(event)+ after that action succeeded, and its +stopped(event)+ after the whole
      # stack stopped (see {StackEvents}).
      #
      # @param listener [#starting, #started, #stopped] answers one of them or more
      # @return [void]
      # @raise [Error] when the listener answers none
      def stack_listener(listener)
        unless %i[starting started stopped].any? { |name| Aethor::Adapters::Hooks.answers?(listener, name) }
          raise Error, "stack listener must respond to starting, started or stopped"
        end

        stack_listeners << listener
      end

      # Declares a configuration kind: a directory of +.aethor/+, next to +workspace.yml+, together with
      # its contract, resolver, reconcile target and inventory (see {ConfigurationKind}).
      #
      # @param attributes [Hash] +:name+, +:directory+, +:contract+, +:resolver+, +:target+, +:inventory+
      # @return [void]
      # @raise [Error] when an attribute is missing or invalid
      def configuration_kind(**attributes)
        configuration_kinds << ConfigurationKind::Factory.build(**attributes)
      end

      # Registers an adapter class in a registry owned by Aethor.
      #
      # @param kind [Symbol] one of {ADAPTER_KINDS}
      # @param adapter_class [Class]
      # @return [void]
      # @raise [Error] when the kind is unknown
      def adapters(kind, adapter_class)
        raise Error, "unknown adapter kind #{kind.inspect}" unless ADAPTER_KINDS.include?(kind)

        adapter_registrations << [kind, adapter_class]
      end

      # Overrides a named policy.
      #
      # @param policy_name [Symbol]
      # @param value [Boolean]
      # @return [void]
      # @raise [Error] when the policy or the value is invalid
      def policy(policy_name, value)
        @policies[Policies.validate_name!(policy_name)] = Policies.validate_value!(policy_name, value)
      end

      # Freezes every contribution.
      #
      # @return [Extension] self
      def finish
        [
          commands_paths,
          doctor_check_classes,
          locale_globs,
          package_names,
          pack_file_names,
          workspace_sections,
          static_site_providers,
          ingress_network_names,
          stack_listeners,
          target_list,
          configuration_kinds,
          adapter_registrations,
          @lists,
          @policies,
        ].each(&:freeze)
        freeze
      end
    end
  end
end
