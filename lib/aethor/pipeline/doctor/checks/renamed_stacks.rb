# frozen_string_literal: true

require_relative "../../pack/workspace/namespace"
require_relative "../../runtime/platform_stack"
require_relative "../next_step"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Finds the stacks this workspace started under a former +metadata.name+ of workspace.yml, which hold
        # the ports the stack needs. +aethor up+ and +aethor init+ stop them. Without a reachable runtime
        # there is nothing to find.
        class RenamedStacks
          SCOPE = "pipeline.doctor.checks.renamed_stacks"

          class << self
            # @return [Symbol]
            def id
              :renamed_stacks
            end

            # @return [Symbol]
            def section = :containers

            # @return [Finding]
            def call
              names = ::Aethor::Pipeline::Runtime::PlatformStack.renamed_stacks
              return Base.ok(id, I18n.t("#{SCOPE}.ok")) if names.empty?

              Base.warning(id, I18n.t("#{SCOPE}.found", names: names.join(", ")), next_step)
            end

            private

            # @return [NextStep]
            def next_step
              NextStep.new(
                action: I18n.t("#{SCOPE}.action"),
                purpose: I18n.t("#{SCOPE}.purpose", name: ::Aethor::Pipeline::Pack::Workspace::Namespace.current),
              )
            end
          end
        end
      end
    end
  end
end
