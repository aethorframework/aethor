# frozen_string_literal: true

require_relative "../../pipeline/runtime/platform_stack"

module Aethor
  module Interactors
    module Concerns
      # When the installation binding moves to another workspace (+aethor init --rebind+, or a seed that replaces a
      # binding whose pack is gone), stops the stacks the workspace bound before started
      # ({Pipeline::Runtime::PlatformStack::RenamedStacks.of_workspace}): they hold the ports the new one needs, and no
      # command reaches them once the binding moved. Says so, and what to run when it cannot.
      #
      # Including classes respond to +#say_status+.
      module PreviousStackRetire
        PREVIOUS_STACK_SCOPE = "interactors.concerns.previous_stack_retire"

        private

        # Callers call it only when the binding moved away from +previous+.
        #
        # @param previous [String] the product root bound before
        # @return [void]
        def retire_previous_stacks(previous)
          @previous_root = previous
          Pipeline::Runtime::PlatformStack.stacks_of_workspace(previous).each { |name| retire_previous_stack(name) }
        end

        def retire_previous_stack(name)
          root = @previous_root
          stack = Pipeline::Runtime::PlatformStack
          if stack.retire_renamed_stack(name) == :retired
            return say_status(:ok, I18n.t("#{PREVIOUS_STACK_SCOPE}.retired", name:, root:), :green)
          end

          command = stack.retire_renamed_stack_command(name)
          say_status(:warn, I18n.t("#{PREVIOUS_STACK_SCOPE}.failed", name:, root:, command:), :yellow)
        end
      end
    end
  end
end
