# frozen_string_literal: true

require_relative "extensions/errors"
require_relative "extensions/static_site"
require_relative "extensions/extension"
require_relative "extensions/registry"
require_relative "extensions/discovery"
require_relative "extensions/loader"

module Aethor
  # Process-wide extension registry.
  #
  # An extension is a gem that sets +spec.metadata["aethor_extension"]+ to a require path.
  # {load!} requires that path for each such gem, and the file calls {register}.
  # The registry is frozen after {load!}.
  module Extensions
    # Loaded on first use: reading services needs the pack, which itself loads this file.
    autoload :Service, File.join(__dir__, "extensions", "service")
    autoload :Services, File.join(__dir__, "extensions", "services")
    autoload :Capabilities, File.join(__dir__, "extensions", "capabilities")

    # Holds the current registry (avoids module instance variables).
    class State
      # @return [Registry]
      attr_reader :registry

      def initialize
        reset
      end

      # @return [void]
      def reset
        @registry = Registry.new
      end
    end
    private_constant :State

    STATE = State.new
    private_constant :STATE

    class << self
      # @param name [String] extension (gem) name
      # @yieldparam extension [Extension]
      # @return [void]
      # @raise [Error] after {load!}, on a duplicate name, or without a block
      def register(name)
        raise Error, "extension #{name} needs a registration block" unless block_given?

        registry.assert_open
        extension = Extension.new(name.to_s)
        yield extension
        registry.add(extension.finish)
      end

      # Discovers and requires every extension gem, then freezes the registry.
      #
      # @param discovery [#call] source of candidates (defaults to installed gems)
      # @return [void]
      # @raise [Error] when an extension cannot be required
      def load!(discovery: Discovery.new)
        Loader.new(registry, discovery).call
      end

      # @return [Array<String>]
      def commands_paths
        registry.commands_paths
      end

      # @return [Array<Class>]
      def doctor_check_classes
        registry.doctor_check_classes
      end

      # @return [Array<String>]
      def locale_globs
        registry.locale_globs
      end

      # @return [Array<String>] gem names registered with +extension.packages+
      def packages
        registry.packages
      end

      # @return [Array<String>] files of +.aethor/+ registered with +extension.pack_files+
      def pack_file_names
        registry.pack_file_names
      end

      # @return [Array<WorkspaceSection>] sections of +workspace.yml+ registered with +extension.workspace_section+
      def workspace_sections
        registry.workspace_sections
      end

      # @return [Array<CapabilityKind>] kinds of capability registered with +extension.capability_kind+
      def capability_kinds
        registry.capability_kinds
      end

      # @param name [Symbol, String]
      # @return [CapabilityKind, nil] the kind of capability an extension added with that name
      def capability_kind(name)
        key = name.to_sym
        capability_kinds.find { |kind| kind.name == key }
      end

      # @return [Array<#entries>] providers registered with +extension.static_sites+
      def static_site_providers
        registry.static_site_providers
      end

      # @return [Array<#starting, #stopped>] listeners registered with +extension.stack_listener+
      def stack_listeners
        registry.stack_listeners
      end

      # @return [Array<#name, #report>] targets registered with +extension.target+
      def targets
        registry.targets
      end

      # @param name [String, nil]
      # @return [#name, #report, nil] the target named +name+
      def target(name)
        targets.find { |target| target.name.to_s == name.to_s }
      end

      # @return [Array<Symbol>] capability kinds registered with +extension.ingress_tcp+
      def ingress_tcp_kinds
        registry.ingress_tcp_kinds
      end

      # @param name [String] a capability's module
      # @return [Hash{Symbol => Object}, nil] how it is reached from the host, from the first provider that knows
      def host_access_endpoint(name)
        registry
          .host_access_providers
          .lazy
          .filter_map { |provider| provider.endpoint(name) }
          .first
      end

      # @yieldreturn [String, nil] the workspace's network domain; asked only when a provider is registered
      # @return [String, nil] the URL of the portal an extension serves in place of the static one, from the first
      #   provider that has one
      def portal_url
        providers = registry.portal_providers
        return if providers.empty?

        domain = yield
        providers.lazy.filter_map { |provider| provider.url(domain:) }.first
      end

      # @return [Array<String>] networks registered with +extension.ingress_networks+
      def ingress_networks
        registry.ingress_networks
      end

      # @return [Array<ConfigurationKind>]
      def configuration_kinds
        registry.configuration_kinds
      end

      # @param name [Symbol, String]
      # @return [ConfigurationKind, nil]
      def configuration_kind(name)
        registry.configuration_kind(name)
      end

      # @param kind [Symbol]
      # @return [Array<Class>] adapter classes registered for +kind+
      def adapters(kind)
        registry.adapters(kind)
      end

      # @param name [Symbol]
      # @return [Boolean]
      def policy(name)
        registry.policy(name)
      end

      # Test-only: replaces the registry with an empty open one.
      #
      # @return [void]
      def reset!
        STATE.reset
      end

      private

      def registry
        STATE.registry
      end
    end
  end
end
