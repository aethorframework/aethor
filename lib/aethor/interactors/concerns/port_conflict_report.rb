# frozen_string_literal: true

require_relative "../../pipeline/runtime/port_conflicts"

module Aethor
  module Interactors
    module Concerns
      # Says, once, which container holds a host port the stack publishes when the stack failed to start, instead of
      # leaving the runtime's own "port is already allocated" lines (one per attempt) as the only explanation.
      #
      # Including classes must respond to +#say_status+.
      module PortConflictReport
        PORT_SCOPE = "interactors.concerns.port_conflict_report"

        private

        # @return [Boolean] whether a conflict was reported
        def report_port_conflicts
          announce_port_conflicts(Pipeline::Runtime::PortConflicts.of_platform_stack)
        end

        def announce_port_conflicts(conflicts)
          return false if conflicts.empty?

          conflicts.each { |conflict| say_status(:error, I18n.t("#{PORT_SCOPE}.held", **conflict.to_h), :red) }
          say_status(:warn, I18n.t("#{PORT_SCOPE}.resolution"), :yellow)
          true
        end
      end
    end
  end
end
