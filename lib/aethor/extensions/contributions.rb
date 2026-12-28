# frozen_string_literal: true

module Aethor
  module Extensions
    # The lists an {Extension} fills, read back by the registry. They live in the +@lists+ hash of the
    # extension, one array per kind of contribution.
    module Contributions
      # @return [Array<ConfigurationKind>]
      def configuration_kinds
        @lists[:configuration_kinds]
      end

      # @return [Array<Array(Symbol, Class)>] adapter registrations as +[kind, class]+
      def adapter_registrations
        @lists[:adapter_registrations]
      end

      # @return [Array<String>] directories holding command files
      def commands_paths
        @lists[:commands_paths]
      end

      # @return [Array<Class>] doctor check classes
      def doctor_check_classes
        @lists[:doctor_check_classes]
      end

      # @return [Array<String>] locale file globs
      def locale_globs
        @lists[:locale_globs]
      end

      # @return [Array<String>] gem names updated together with aethor
      def package_names
        @lists[:package_names]
      end

      # @return [Array<String>] names of the YAML files of +.aethor/+ that the extension owns
      def pack_file_names
        @lists[:pack_file_names]
      end

      # @return [Array<WorkspaceSection>] the sections of +workspace.yml+ that the extension owns
      def workspace_sections
        @lists[:workspace_sections]
      end

      # @return [Array<CapabilityKind>] the kinds of capability that the extension adds
      def capability_kinds
        @lists[:capability_kinds]
      end

      # @return [Array<#entries>] the providers of static sites
      def static_site_providers
        @lists[:static_site_providers]
      end

      # @return [Array<#starting, #stopped>] the listeners of the workspace's stack
      def stack_listeners
        @lists[:stack_listeners]
      end

      # @return [Array<#name, #report>] the targets of +aethor status+ and +aethor rebuild+
      def target_list
        @lists[:target_list]
      end

      # @return [Array<Symbol>] the capability kinds the workspace's ingress also routes by TCP
      def ingress_tcp_list
        @lists[:ingress_tcp_list]
      end

      # @return [Array<#endpoint>] how capabilities with no host port are reached from the host
      def host_access_providers
        @lists[:host_access_providers]
      end

      # @return [Array<#url>] who serves the apps portal in place of the static one
      def portal_providers
        @lists[:portal_providers]
      end

      # @return [Array<String>] the container networks the workspace's ingress joins
      def ingress_network_names
        @lists[:ingress_network_names]
      end
    end
  end
end
