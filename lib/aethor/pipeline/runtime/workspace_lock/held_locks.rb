# frozen_string_literal: true

module Aethor
  module Pipeline
    module Runtime
      class WorkspaceLock
        # The locks this process holds in one workspace, by lock file and mode, so a verb that runs another inside
        # the same process does not take a lock twice.
        class HeldLocks
          # @return [Hash{String => HeldLocks}]
          REGISTRY = Hash.new { |registry, root| registry[root] = new }
          private_constant :REGISTRY

          class << self
            # @param root [String] the workspace's product root
            # @return [HeldLocks]
            def of(root) = REGISTRY[root]
          end

          def initialize
            @modes = {}
          end

          # @param claims [Array<Claim>]
          # @return [Array<Claim>] the ones not held yet, one for each file (the strongest mode asked), in the order
          #   they are taken
          # @raise [Upgrade] when one is held shared and asked exclusive
          def missing(claims)
            Claim.strongest(claims).reject { |claim| claim.covered_in?(@modes) }.sort_by(&:order)
          end

          # @param claims [Array<Claim>]
          # @return [void]
          def add(claims) = @modes.merge!(claims.to_h(&:entry))

          # @param claims [Array<Claim>]
          # @return [void]
          def remove(claims) = claims.map(&:file).each { |file| @modes.delete(file) }
        end
      end
    end
  end
end
