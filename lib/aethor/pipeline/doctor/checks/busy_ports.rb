# frozen_string_literal: true

require_relative "../../runtime/port_conflicts"
require_relative "../next_step"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Finds the containers of other projects that hold a host port the rendered stack publishes, which makes
        # `aethor up` fail with "port is already allocated". A stack not rendered yet, or a runtime that does not
        # answer, has nothing to find.
        class BusyPorts
          SCOPE = "pipeline.doctor.checks.busy_ports"

          class << self
            # @return [Symbol]
            def id
              :busy_ports
            end

            # @return [Symbol]
            def section = :containers

            # @return [Finding]
            def call
              conflicts = ::Aethor::Pipeline::Runtime::PortConflicts.of_platform_stack
              return Base.ok(id, I18n.t("#{SCOPE}.ok")) if conflicts.empty?

              Base.error(id, I18n.t("#{SCOPE}.found", ports: held(conflicts)), next_steps)
            end

            private

            # @param conflicts [Array<Runtime::PortConflicts::Conflict>]
            # @return [String] each port and its container
            def held(conflicts)
              conflicts.map { |conflict| I18n.t("#{SCOPE}.held", **conflict.to_h) }.join(", ")
            end

            # @return [Array<NextStep>]
            def next_steps
              %i[stop start].map do |step|
                NextStep.new(action: I18n.t("#{SCOPE}.#{step}.action"), purpose: I18n.t("#{SCOPE}.#{step}.purpose"))
              end
            end
          end
        end
      end
    end
  end
end
