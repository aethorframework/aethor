# frozen_string_literal: true

require_relative "../../runtime/platform_stack"
require_relative "../errors"
require_relative "../observation"
require_relative "../resource"
require_relative "../schema"

module Aethor
  module Pipeline
    module Reconcile
      module Resources
        # Local Compose ensure resource via {Pipeline::Runtime::PlatformStack}.
        #
        # Desired: rendered platform stack is running. Observe → CREATE when down,
        # NOOP when up.
        class LocalStack < Resource
          OUTCOMES = { create: :created, update: :updated, replace: :updated }.freeze

          # @param stack [Class] lifecycle façade (defaults to {Pipeline::Runtime::PlatformStack})
          # @param ca_trust [Symbol] +:install+ forwards an OS trust-store install to stack
          #   start/refresh; +:skip+ does not
          def initialize(stack: Pipeline::Runtime::PlatformStack, ca_trust: :skip)
            super()
            @stack = stack
            trust = ca_trust == :install
            @refresh_plan = Runtime::RenderPlan.build(refresh: true, install_ca: trust)
            @start_plan = Runtime::RenderPlan.build(refresh: false, install_ca: trust)
          end

          # @return [String]
          def identity
            Schema::LOCAL_STACK_IDENTITY
          end

          # @return [Observation]
          def observe
            return unavailable_observation unless @stack.available?

            running = @stack.running?
            Observation.build(
              identity:,
              present: running,
              matched: running,
              details: { running:, available: true },
            )
          end

          # @param observation [Observation]
          # @return [Symbol]
          def diff(observation)
            observation.matched ? :noop : create_action
          end

          # @param action [Symbol]
          # @return [Symbol]
          def reconcile(action)
            return :noop if action == :noop

            ensure_stack
            OUTCOMES.fetch(action, :created)
          end

          private

          def create_action
            :create
          end

          def unavailable_observation
            Observation.build(
              identity:,
              present: false,
              matched: false,
              details: { available: false },
            )
          end

          def ensure_stack
            raise_unavailable unless @stack.available?

            refresh_compose
            start_compose
          end

          def refresh_compose
            refresh = @stack.refresh(plan: @refresh_plan)
            raise Error, ["compose refresh failed for #{identity}"] if refresh == :failed
            raise_unavailable if refresh == :unavailable
          end

          def start_compose
            start_result = @stack.start(plan: @start_plan)
            raise_unavailable if start_result == :unavailable
            return if start_result == :started

            raise Error, ["compose start failed for #{identity} (#{start_result})"]
          end

          def raise_unavailable
            raise Error, ["runtime unavailable for #{identity}"]
          end
        end
      end
    end
  end
end
