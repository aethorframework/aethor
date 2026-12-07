# frozen_string_literal: true

module Aethor
  module Pipeline
    module Runtime
      # Orchestrates local availability then dependent probes.
      #
      # Hosts implement +local_availability+ (any object responding to
      # +available?+) and optionally override +dependents+. On success, returns
      # the successful local probe — no domain-specific result type required.
      module DependentAvailability
        # @return [#available?]
        def availability
          probe = local_availability
          return probe unless probe.available?

          first_unavailable_dependent || probe
        end

        # @return [Array<#availability>]
        def dependents
          []
        end

        private

        def first_unavailable_dependent
          dependents.map(&:availability).find { |result| !result.available? }
        end
      end
    end
  end
end
