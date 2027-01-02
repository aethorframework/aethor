# frozen_string_literal: true

require_relative "../pack/paths"
require_relative "workspace_lock/acquisition"
require_relative "workspace_lock/claim"
require_relative "workspace_lock/held_locks"
require_relative "workspace_lock/holder"
require_relative "workspace_lock/records"

module Aethor
  module Pipeline
    module Runtime
      # What the verbs that write a workspace take so two processes of aethor do not write one thing at once: a lock
      # for each thing a verb writes, taken across processes with +flock+ and without waiting. A second verb that needs
      # what another holds fails at once and names the lock that is busy and the verb that holds it. The system lets a
      # lock go when its process ends, so a verb that was killed leaves none behind.
      #
      # A lock has a level and a mode ({Claim}). The levels are the workspace's +definition+ (workspace.yml, the
      # profiles, aethor.lock, the active profile), its +render+ (what aethor generates from the definition), a
      # +node+ (the containers of one service) and a +checkout+ (one service's clone). A +shared+ lock lets other
      # shared ones of the same file in; an +exclusive+ one lets nothing in. {WorkspaceClaims} says what each verb
      # takes.
      #
      # The locks of one verb are taken in one order (by level, then by name), and the ones taken are let go when one
      # of them is refused, so two verbs never wait for each other. A verb that runs another inside the same process
      # holds each lock once: what the outer one holds is not taken again, and a nested request for a stronger mode
      # than the one held is a mistake ({Upgrade}).
      class WorkspaceLock
        DIRECTORY = "locks"
        # The option that names the workspace: the lock files are in it already, so the record leaves it out.
        WORKSPACE_OPTIONS = %w[-w --workspace].freeze

        # The workspace is busy with another verb.
        class Held < StandardError
          # @return [Holder]
          attr_reader :holder
          # @return [Claim, nil] what was refused
          attr_reader :claim

          # @param holder [Holder]
          # @param claim [Claim, nil]
          def initialize(holder, claim = nil)
            @holder = holder
            @claim = claim
            super(
              I18n.t(
                "pipeline.runtime.workspace_lock.held",
                what: claim&.label || "workspace",
                command: holder.command || "aethor",
                pid: holder.pid || "?",
              ),
            )
          end
        end

        # A verb asked, inside another that holds a lock shared, for it exclusive: the outer verb must ask for the
        # stronger mode.
        class Upgrade < StandardError
          # @param claim [Claim]
          def initialize(claim)
            super("#{claim.label} is held shared by this process and asked exclusive: ask for it exclusive first")
          end
        end

        class << self
          # Runs the block holding the locks; what an outer block of this process holds is not taken again.
          #
          # @param root [String] the workspace's product root
          # @param claims [Array<Claim>] what the block needs
          # @param command [String] what the holder runs, as the records show it
          # @yield
          # @return [Object] the block's result
          # @raise [Held] when another process holds one of them
          # @raise [Upgrade] when this process holds one of them shared and the block needs it exclusive
          def hold(root, claims, command: invocation, &)
            held = HeldLocks.of(root)
            missing = held.missing(claims)
            return yield if missing.empty?

            new(root, command:).hold(missing, held, &)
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
        # @param command [String] what the holder runs, as the records show it
        def initialize(root, command:)
          @directory = File.join(Pack::Paths.state_dir(root), DIRECTORY)
          @command = command
        end

        # @return [String] where the lock files are
        attr_reader :directory

        # @param claims [Array<Claim>] in the order they are taken
        # @param held [HeldLocks] what this process holds, to add them to while the block runs
        # @yield
        # @return [Object]
        # @raise [Held]
        def hold(claims, held)
          Acquisition.new(directory, claims, Records.new(directory, command: @command)).hold do
            held.add(claims)
            yield
          ensure
            held.remove(claims)
          end
        end
      end
    end
  end
end
