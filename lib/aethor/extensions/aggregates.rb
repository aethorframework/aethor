# frozen_string_literal: true

module Aethor
  module Extensions
    # What the registry reads from its extensions: each list is the lists of every extension, in
    # registration order. Included by {Registry}, which holds +@extensions+.
    module Aggregates
      # @return [Array<String>] directories holding command files
      def commands_paths
        @extensions.flat_map(&:commands_paths)
      end

      # @return [Array<Class>]
      def doctor_check_classes
        @extensions.flat_map(&:doctor_check_classes)
      end

      # @return [Array<String>]
      def locale_globs
        @extensions.flat_map(&:locale_globs)
      end

      # @return [Array<String>] the files of +.aethor/+ that extensions own
      def pack_file_names
        @extensions.flat_map(&:pack_file_names)
      end

      # @return [Array<WorkspaceSection>] the sections of +workspace.yml+ that extensions own
      def workspace_sections
        @extensions.flat_map(&:workspace_sections)
      end

      # @return [Array<CapabilityKind>] the kinds of capability that extensions add
      def capability_kinds
        @extensions.flat_map(&:capability_kinds)
      end

      # @return [Array<#entries>] the providers of static sites
      def static_site_providers
        @extensions.flat_map(&:static_site_providers)
      end

      # @return [Array<#starting, #stopped>] the listeners of the workspace's stack
      def stack_listeners
        @extensions.flat_map(&:stack_listeners)
      end

      # @return [Array<#name, #report>] the targets of +aethor status+ and +aethor rebuild+, in registration order
      def targets
        @extensions.flat_map(&:target_list)
      end

      # @return [Array<Symbol>] the capability kinds the workspace's ingress also routes by TCP, each once
      def ingress_tcp_kinds
        @extensions.flat_map(&:ingress_tcp_list).uniq
      end

      # @return [Array<#endpoint>] the host access providers, in registration order
      def host_access_providers
        @extensions.flat_map(&:host_access_providers)
      end

      # @return [Array<#url>] the portal providers, in registration order
      def portal_providers
        @extensions.flat_map(&:portal_providers)
      end

      # @return [Array<String>] the container networks the workspace's ingress joins, each once
      def ingress_networks
        @extensions.flat_map(&:ingress_network_names).uniq
      end

      # @return [Array<ConfigurationKind>]
      def configuration_kinds
        @extensions.flat_map(&:configuration_kinds)
      end
    end
  end
end
