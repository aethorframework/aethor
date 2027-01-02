# frozen_string_literal: true

require "fileutils"
require "json"
require "time"

require_relative "holder"

module Aethor
  module Pipeline
    module Runtime
      class WorkspaceLock
        # Who holds each lock, for the message of a verb that is refused. Each holder writes a record of its own (a
        # shared lock has several), named by its process, next to the lock file; a record is deleted when its holder
        # lets go, and one a killed process left is ignored and deleted when it is read.
        class Records
          # @param directory [String] where the lock files are
          # @param command [String] what this process runs, as the records show it
          def initialize(directory, command:)
            @directory = directory
            @command = command
          end

          # @param claim [Claim]
          # @return [void]
          def write(claim)
            path = path_of(claim)
            FileUtils.mkdir_p(File.dirname(path))
            File.write(path, JSON.generate(record(claim)))
          end

          # @param claim [Claim]
          # @return [void]
          def delete(claim) = FileUtils.rm_f(path_of(claim))

          # @param claim [Claim] a lock that refused
          # @return [Holder] one whose process runs, the exclusive one first; nobody known when there is none
          def holder_of(claim)
            records = Dir.glob(File.join(@directory, "#{claim.file}.holders", "*"))
            holders = records.filter_map { |path| Holder.live(path) }
            holders.min_by(&:rank) || Holder.unknown
          end

          private

          def record(claim) = { pid: Process.pid, command: @command, since: Time.now.utc.iso8601, mode: claim.mode }

          def path_of(claim, pid = Process.pid) = File.join(@directory, "#{claim.file}.holders", pid.to_s)
        end
      end
    end
  end
end
