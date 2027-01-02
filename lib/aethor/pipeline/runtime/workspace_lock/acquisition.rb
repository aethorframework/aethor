# frozen_string_literal: true

require "fileutils"

require_relative "records"

module Aethor
  module Pipeline
    module Runtime
      class WorkspaceLock
        # Takes a set of locks without waiting, in the order it is given, and lets them go when the block ends or one
        # of them is refused.
        class Acquisition
          # A lock taken: its claim and the open file that holds it.
          Taken = Data.define(:claim, :file) do
            # @param records [Records]
            # @return [void]
            def release(records)
              records.delete(claim)
              file.flock(File::LOCK_UN)
              file.close
            end
          end

          # @param directory [String] where the lock files are
          # @param claims [Array<Claim>] in the order they are taken
          # @param records [Records]
          def initialize(directory, claims, records)
            @directory = directory
            @claims = claims
            @records = records
          end

          # @yield with every lock held
          # @return [Object] the block's result
          # @raise [Held] when another process holds one of them
          def hold
            FileUtils.mkdir_p(@directory)
            taken = []
            begin
              take_all(taken)
              yield
            ensure
              taken.reverse_each { |lock| lock.release(@records) }
            end
          end

          private

          def take_all(taken) = @claims.each { |claim| taken << take(claim) }

          def take(claim)
            file = File.open(File.join(@directory, claim.file), File::RDWR | File::CREAT, 0o600)
            return refuse(file, claim) unless file.flock(MODES.fetch(claim.mode) | File::LOCK_NB)

            @records.write(claim)
            Taken.new(claim:, file:)
          end

          def refuse(file, claim)
            file.close
            raise Held.new(@records.holder_of(claim), claim)
          end
        end
      end
    end
  end
end
