# frozen_string_literal: true

require "fileutils"
require "json"
require "set"
require "time"

require_relative "../pack/paths"

module Aethor
  module Pipeline
    module Runtime
      # One verb that writes a workspace at a time, across processes: a terminal and a process that runs `aethor` for
      # the workspace (an extension's job) do not start, stop, rebuild or change it at once. The lock is an exclusive
      # +flock+ on +.aethor/state/workspace.lock+, taken without waiting: a second verb fails at once and names the
      # one that holds it, which the lock file records. The system lets the lock go when its process ends, so a verb
      # that was killed leaves none behind. A verb that runs another inside the same process holds it once. The steps
      # that write take it ({Interactors::Concerns::HoldsWorkspaceLock}), after any question they ask.
      class WorkspaceLock
        BASENAME = "workspace.lock"
        # The option that names the workspace: the lock file is in it already, so the record leaves it out.
        WORKSPACE_OPTIONS = %w[-w --workspace].freeze

        # Who holds the lock: its process, the command it runs and when it took it. Each may be unknown (nil) for a
        # lock file that says nothing readable.
        Holder = Data.define(:pid, :command, :since) do
          class << self
            # @param path [String] the lock file
            # @return [Holder] who it says holds the lock
            def read(path)
              fields = JSON.parse(File.read(path), symbolize_names: true)
              fields = {} unless fields.is_a?(Hash)
              new(**members.to_h { |member| [member, nil] }, **fields.slice(*members))
            rescue JSON::ParserError, SystemCallError
              new(pid: nil, command: nil, since: nil)
            end
          end
        end

        # The workspace is busy with another verb.
        class Held < StandardError
          # @return [Holder]
          attr_reader :holder

          # @param holder [Holder]
          def initialize(holder)
            @holder = holder
            command = holder.command || "aethor"
            super(I18n.t("pipeline.runtime.workspace_lock.held", command:, pid: holder.pid || "?"))
          end
        end

        # The roots whose lock this process holds.
        HELD = Set.new
        private_constant :HELD

        class << self
          # Runs the block holding the lock of the workspace; a block that runs inside another that holds it runs as
          # it is.
          #
          # @param root [String] the workspace's product root
          # @param command [String] what the holder runs, as the lock file records it
          # @yield
          # @return [Object] the block's result
          # @raise [Held] when another process holds it
          def hold(root, command: invocation)
            return yield if HELD.include?(root)

            new(root, command:).hold do
              HELD.add(root)
              yield
            ensure
              HELD.delete(root)
            end
          end

          # @param argv [Array<String>] the arguments of the process
          # @return [String] the command as a person reads it, without the option that names the workspace
          def invocation(argv = ARGV)
            kept = argv.each_with_index.reject do |word, index|
              WORKSPACE_OPTIONS.include?(word) || (index.positive? && WORKSPACE_OPTIONS.include?(argv[index - 1]))
            end
            ["aethor", *kept.map(&:first)].join(" ")
          end
        end

        # @param root [String]
        # @param command [String] what the holder runs, as the lock file records it
        def initialize(root, command:)
          @path = File.join(Pack::Paths.state_dir(root), BASENAME)
          @command = command
        end

        # @return [String] the lock file
        attr_reader :path

        # @yield
        # @return [Object]
        # @raise [Held]
        def hold
          FileUtils.mkdir_p(File.dirname(path))
          File.open(path, File::RDWR | File::CREAT, 0o600) do |file|
            raise Held, holder unless file.flock(File::LOCK_EX | File::LOCK_NB)

            record
            yield
          ensure
            file.flock(File::LOCK_UN)
          end
        end

        # @return [Holder] who the lock file says holds it
        def holder = Holder.read(path)

        private

        def record = File.write(path, JSON.generate(pid: Process.pid, command: @command, since: Time.now.utc.iso8601))
      end
    end
  end
end
