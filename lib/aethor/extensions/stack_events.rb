# frozen_string_literal: true

require_relative "../adapters/hooks"

module Aethor
  module Extensions
    # What the workspace's stack is about to do, or did, as the listeners of +extension.stack_listener+ hear it.
    #
    # @!attribute action [Symbol] the runtime action (+:up+, +:restart+, +:stop+, +:down+, +:purge+)
    # @!attribute services [Array<String>] the services it names; empty for the whole stack
    StackEvent = Data.define(:action, :services) do
      # @return [Boolean] whether the action is for the whole stack
      def whole_stack?
        services.empty?
      end

      # @return [Boolean] whether the action starts containers
      def starting?
        StackEvents::STARTING.include?(action)
      end

      # @return [Boolean] whether the action stops the whole stack
      def stopping?
        StackEvents::STOPPING.include?(action) && whole_stack?
      end
    end

    # Tells the stack listeners about the runtime actions on the workspace's own stack: +starting(event)+ before an
    # action that starts containers, so that what they need outside the stack (a network made elsewhere) exists;
    # +started(event)+ after it succeeded, for what can only start once the stack's own containers have been
    # recreated (a port they held); +stopped(event)+ after the whole stack stopped; and +changed(event)+ after any
    # action succeeded, a service of its own included, for what shows the state of the stack. All four are optional.
    # A listener that cannot do its part raises {Pipeline::Networking::NetworkingError}, and the action fails as a
    # render does.
    module StackEvents
      STARTING = %i[up restart].freeze
      STOPPING = %i[stop down purge].freeze

      module_function

      # @param action [Symbol]
      # @param services [Array<String>]
      # @param listeners [Array<Object>]
      # @yieldreturn [#success] the result of the action
      # @return [Object] what the block returns
      def around(action, services, listeners)
        event = StackEvent.new(action:, services: services.dup.freeze)
        notify(listeners, :starting, event) if event.starting?
        yield.tap { |result| after(listeners, event) if result.success }
      end

      # +started+ after an action that started containers, +stopped+ after the whole stack stopped, then +changed+.
      def after(listeners, event)
        name = if event.starting?
          :started
        elsif event.stopping?
          :stopped
        end
        notify(listeners, name, event) if name
        notify(listeners, :changed, event)
      end

      def notify(listeners, name, event)
        listeners.each { |listener| Aethor::Adapters::Hooks.call(listener, name, event) }
      end

      private_class_method :after, :notify
    end
  end
end
