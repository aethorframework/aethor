# frozen_string_literal: true

module Aethor
  module Pipeline
    module Reconcile
      module Pins
        # Projects product `aethor.lock` module entries to a name => digest map.
        class LockDigests
          # @param lock [Lock::Document, nil]
          def initialize(lock)
            @lock = lock
          end

          # @return [Hash{String => String}] non-blank digests keyed by module name
          def to_h
            return {} unless @lock

            @lock.modules.each_with_object({}) do |(name, entry), memo|
              digest = entry.digest.to_s.strip
              memo[name.to_s] = digest unless digest.empty?
            end
          end
        end
      end
    end
  end
end
