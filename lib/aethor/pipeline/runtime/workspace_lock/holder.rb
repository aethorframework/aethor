# frozen_string_literal: true

require "fileutils"
require "json"

module Aethor
  module Pipeline
    module Runtime
      class WorkspaceLock
        # Who holds a lock: its process, the command it runs, when it took it and in which mode. Each may be unknown
        # (nil) for a record that says nothing readable.
        Holder = Data.define(:pid, :command, :since, :mode) do
          class << self
            # @param path [String] a holder's record
            # @return [Holder]
            def read(path)
              fields = JSON.parse(File.read(path), symbolize_names: true)
              fields = {} unless fields.is_a?(Hash)
              new(**unknown.to_h, **fields.slice(*members))
            rescue JSON::ParserError, SystemCallError
              unknown
            end

            # @param path [String] a holder's record
            # @return [Holder, nil] its holder, or nil (and the record is deleted) when its process ended
            def live(path)
              holder = read(path)
              return holder if holder.alive?

              FileUtils.rm_f(path)
              nil
            end

            # @return [Holder] nobody is known to hold it
            def unknown = new(pid: nil, command: nil, since: nil, mode: nil)
          end

          # @return [Boolean] whether the holder's process still runs; a record left by a process that ended does not
          def alive?
            return false unless pid

            Process.kill(0, Integer(pid))
            true
          rescue Errno::ESRCH
            false
          rescue Errno::EPERM
            true
          end

          # @return [Integer] what orders the holders that refuse a lock: the exclusive one first
          def rank = mode.to_s == "exclusive" ? 0 : 1
        end
      end
    end
  end
end
