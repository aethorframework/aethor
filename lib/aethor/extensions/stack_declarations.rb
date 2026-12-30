# frozen_string_literal: true

require_relative "../adapters/hooks"
require_relative "errors"
require_relative "target"

module Aethor
  module Extensions
    # What an extension declares about the workspace's stack and the host it runs on: a listener of the stack, the
    # networks its ingress joins, targets of +aethor status+ and +aethor rebuild+, and how a capability with no host
    # port is reached. Included by {Extension}, whose +@lists+ ({Contributions}) holds what they record.
    module StackDeclarations
      # What a container runtime accepts as the name of a network.
      NETWORK_NAME = /\A[a-zA-Z0-9][a-zA-Z0-9_.-]*\z/

      # Declares how a capability that publishes no host port is reached from the host, for an extension that turns
      # the +host_ports+ policy off: the provider answers +endpoint(name)+ with the connection fields that reach it
      # (+host+, +port+ and +ssl_mode+ of an entry in front of the stacks, or the +command+ that opens a way, such as
      # a forward), or nil. The apps portal shows them where it would show the host and the port.
      #
      # @param provider [#endpoint]
      # @return [void]
      # @raise [Error] when the provider does not answer +endpoint+
      def host_access(provider)
        unless Aethor::Adapters::Hooks.answers?(provider, :endpoint)
          raise Error, "host access provider must respond to endpoint"
        end

        host_access_providers << provider
      end

      # Declares who serves the apps portal in place of the static one: the provider answers +url(domain:)+ with the
      # portal's URL for the workspace's network domain, or nil to leave the static portal. The commands that show
      # the portal print that URL, and the stack does not render the static portal while a provider answers one.
      #
      # @param provider [#url]
      # @return [void]
      # @raise [Error] when the provider does not answer +url+
      def portal(provider)
        unless Aethor::Adapters::Hooks.answers?(provider, :url)
          raise Error, "portal provider must respond to url"
        end

        portal_providers << provider
      end

      # Declares a target of +aethor status+ and +aethor rebuild+ besides the stack's services (see {Target}).
      #
      # @param target [#name, #report]
      # @return [void]
      # @raise [Error] when the target is not valid
      def target(target)
        target_list << Target.validate(target)
      end

      # Declares capabilities the workspace's ingress also routes by TCP, each module on its own port and only
      # inside the networks the ingress is on (see {Pipeline::Networking::IngressTcp}), for an entry in front of the
      # stacks that reaches a capability with no host port through the ingress.
      #
      # @param kinds [Array<Symbol>] capability kinds, such as +:database+
      # @return [void]
      # @raise [Error] when a kind is not a symbol
      def ingress_tcp(*kinds)
        invalid = kinds.grep_v(Symbol)
        raise Error, "ingress TCP kinds must be symbols: #{invalid.join(", ")}" unless invalid.empty?

        ingress_tcp_list.concat(kinds)
      end

      # Declares container networks, made outside the workspace, that the workspace's ingress joins, so that an
      # entry the extension runs in front of the stacks reaches it there (see {Pipeline::Networking::IngressNetworks}).
      #
      # @param names [Array<String>]
      # @return [void]
      # @raise [Error] when a name is not a container network name
      def ingress_networks(*names)
        invalid = names.reject { |name| name.is_a?(String) && name.match?(NETWORK_NAME) }
        raise Error, "invalid ingress network names: #{invalid.join(", ")}" unless invalid.empty?

        ingress_network_names.concat(names)
      end

      # Declares a listener of the workspace's stack: aethor calls its +starting(event)+ before an action that
      # starts containers, its +started(event)+ after that action succeeded, its +stopped(event)+ after the whole
      # stack stopped, and its +changed(event)+ after any action succeeded (see {StackEvents}).
      #
      # @param listener [#starting, #started, #stopped, #changed] answers one of them or more
      # @return [void]
      # @raise [Error] when the listener answers none
      def stack_listener(listener)
        unless %i[starting started stopped changed].any? { |name| Aethor::Adapters::Hooks.answers?(listener, name) }
          raise Error, "stack listener must respond to starting, started, stopped or changed"
        end

        stack_listeners << listener
      end
    end
  end
end
