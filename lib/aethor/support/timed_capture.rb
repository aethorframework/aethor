# frozen_string_literal: true

require "open3"

module Aethor
  module Support
    # Runs a command and captures its output, killing it when it runs past a deadline.
    #
    # Reads stdout and stderr with +IO.select+ (no threads), so a slow command cannot block
    # the caller for longer than +seconds+.
    class TimedCapture
      TIMED_OUT = "timed out"
      CHUNK = 4096

      # @param seconds [Numeric]
      def initialize(seconds)
        @seconds = seconds
      end

      # @param spawn [Array] Open3 spawn arguments (optional env hash, command, args)
      # @param options [Hash] Open3 options (+:chdir+)
      # @return [Array(String, String, Boolean)] stdout, stderr, success
      def call(spawn, options)
        Open3.popen3(*spawn, **options) do |stdin, stdout, stderr, waiter|
          stdin.close
          Session.new(waiter, stdout, stderr, deadline).result
        end
      end

      private

      def deadline
        Process.clock_gettime(Process::CLOCK_MONOTONIC) + @seconds
      end

      # One running child: drains its pipes until they close or the deadline passes.
      class Session
        # @param waiter [Process::Waiter]
        # @param stdout [IO]
        # @param stderr [IO]
        # @param deadline [Float] monotonic clock seconds
        def initialize(waiter, stdout, stderr, deadline)
          @waiter = waiter
          @buffers = [stdout, stderr].to_h { |io| [io, +""] }
          @open = [stdout, stderr]
          @deadline = deadline
        end

        # @return [Array(String, String, Boolean)]
        def result
          drain
          return timed_out unless @open.empty?

          [*@buffers.values, @waiter.value.success?]
        end

        private

        def drain
          until @open.empty?
            ready = IO.select(@open, nil, nil, remaining)
            break unless ready

            ready.first.each { |io| read_chunk(io) }
          end
        end

        def remaining
          [@deadline - Process.clock_gettime(Process::CLOCK_MONOTONIC), 0].max
        end

        def read_chunk(io)
          chunk = io.read_nonblock(CHUNK, exception: false)
          return @open.delete(io) unless chunk

          @buffers[io] << chunk unless chunk == :wait_readable
        end

        def timed_out
          Process.kill("KILL", @waiter.pid)
          @waiter.join
          output_with(TIMED_OUT)
        rescue Errno::ESRCH
          output_with("")
        end

        def output_with(note)
          stdout, stderr = @buffers.values
          [stdout, "#{stderr}#{note}", false]
        end
      end
      private_constant :Session
    end
  end
end
