# frozen_string_literal: true

require_relative "../../pipeline/runtime/platform_stack"

module Aethor
  module Interactors
    module Concerns
      # Before the stack starts, stops the stacks this workspace started under a former +metadata.name+
      # ({Pipeline::Runtime::PlatformStack::RenamedStacks}): they hold the ports the stack needs, and no other
      # command reaches them once the name changed. Says so, and what to run when it cannot.
      #
      # Including classes respond to +#say_status+.
      module RenamedStackRetire
        RENAMED_STACK_SCOPE = "interactors.concerns.renamed_stack_retire"

        private

        # @return [void]
        def retire_renamed_stacks
          Pipeline::Runtime::PlatformStack.renamed_stacks.each { |name| retire_renamed_stack(name) }
        end

        def retire_renamed_stack(name)
          stack = Pipeline::Runtime::PlatformStack
          if stack.retire_renamed_stack(name) == :retired
            return say_status(:ok, I18n.t("#{RENAMED_STACK_SCOPE}.retired", name:), :green)
          end

          command = stack.retire_renamed_stack_command(name)
          say_status(:warn, I18n.t("#{RENAMED_STACK_SCOPE}.failed", name:, command:), :yellow)
        end
      end
    end
  end
end
