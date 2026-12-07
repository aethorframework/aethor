# frozen_string_literal: true

require "interactor"

module Interactor
  # Ordered pipeline with optional steps gated by context booleans.
  #
  # Extension of the +interactor+ gem (not domain logic). Consent and policy
  # must be resolved before {.call}; this module only filters and runs steps.
  #
  #   class Implode
  #     include Interactor::Flow
  #
  #     flow SoftStopStack, UninstallTools, RemoveRepos, RemoveArtifacts
  #     optional UninstallTools, RemoveRepos
  #   end
  #
  # Optional steps use a derived context key (demodulize → snake_case), e.g.
  # +UninstallTools+ → +:uninstall_tools+. Missing keys are falsy (skipped).
  #
  # Verbose skip messaging is opt-in: the host may implement +#verbose?+ and
  # +#say_status+ (e.g. a Thor-backed interactor base). Without them, skips
  # are silent.
  #
  # Does not alter {Interactor::Organizer}; use +organize+ for fixed pipelines.
  module Flow
    class << self
      def included(base)
        base.extend(ClassMethods)
        base.include(InstanceMethods)
      end
    end

    # DSL and key derivation for {Flow}.
    module ClassMethods
      # Declares the full ordered pipeline (source of truth).
      #
      # @param steps [Array<Class>] interactor classes
      # @return [void]
      def flow(*steps)
        list = steps.flatten
        raise ArgumentError, "flow steps must be unique" unless list == list.uniq

        self.flow_steps = list
        validate_optional_subset!
      end

      # Marks steps that run only when their context boolean is truthy.
      # Each step must already appear in {#flow}.
      #
      # @param steps [Array<Class>] interactor classes
      # @return [void]
      def optional(*steps)
        list = steps.flatten
        raise ArgumentError, "optional steps must be unique" unless list == list.uniq

        self.optional_steps = list
        validate_optional_subset!
      end

      # @return [Array<Class>]
      def flow_steps
        @flow_steps || [] # rubocop:disable ThreadSafety/ClassInstanceVariable -- per-class DSL like Organizer
      end

      # @return [Array<Class>]
      def optional_steps
        @optional_steps || [] # rubocop:disable ThreadSafety/ClassInstanceVariable -- per-class DSL like Organizer
      end

      # Derives the context boolean key for a step class.
      #
      # @param step [Class]
      # @return [Symbol] e.g. +UninstallTools+ → +:uninstall_tools+
      # :reek:UtilityFunction -- pure derivation exposed on the Flow host class
      def context_key_for(step)
        step.name.split("::").last
          .gsub(/([a-z\d])([A-Z])/, '\1_\2')
          .downcase
          .to_sym
      end

      private

      def flow_steps=(list)
        @flow_steps = list # rubocop:disable ThreadSafety/ClassInstanceVariable -- per-class DSL like Organizer
      end

      def optional_steps=(list)
        @optional_steps = list # rubocop:disable ThreadSafety/ClassInstanceVariable -- per-class DSL like Organizer
      end

      def validate_optional_subset!
        return if flow_steps.empty? || optional_steps.empty?

        unknown = optional_steps - flow_steps
        return if unknown.empty?

        names = unknown.map(&:name).join(", ")
        raise ArgumentError, "optional steps not in flow: #{names}"
      end
    end

    # Runtime filtering and invocation for {Flow}.
    module InstanceMethods
      # Runs enabled flow steps in order via +call!+.
      #
      # @return [void]
      def call
        run_flow_steps
      end

      private

      def run_flow_steps
        self.class.flow_steps.each do |step|
          next skip_optional_step(step) if skip_optional?(step)

          step.call!(context)
        end
      end

      def skip_optional?(step)
        optional_step?(step) && !step_enabled?(step)
      end

      def optional_step?(step)
        self.class.optional_steps.include?(step)
      end

      def step_enabled?(step)
        key = self.class.context_key_for(step)
        !!context.public_send(key)
      end

      def skip_optional_step(step)
        announce_optional_skip(step) if optional_skip_verbose?
      end

      # Host may omit verbose? (duck-typed; see module docs).
      # :reek:ManualDispatch
      def optional_skip_verbose?
        respond_to?(:verbose?, true) && verbose?
      end

      # Host may omit say_status (duck-typed; see module docs).
      # :reek:ManualDispatch
      def announce_optional_skip(step)
        return unless respond_to?(:say_status, true)

        key = self.class.context_key_for(step)
        label = step.name.split("::").last
        say_status(:skip, "#{label} (#{key}=false)", :yellow)
      end
    end
  end
end
