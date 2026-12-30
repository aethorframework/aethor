# frozen_string_literal: true

require "json"

module Aethor
  module Pipeline
    module Runtime
      class PlatformStack
        # The verbs `aethor` runs on a workspace and on each of its services, and the states of a node they make
        # sense in, as data: whatever shows a workspace (a page, another tool) reads this instead of keeping its own
        # list, so a verb or a state that changes here changes there.
        #
        # Nothing in it runs anything. A verb is a +words+ list of the command (the operand of a verb that takes one
        # goes after its first word), what it +takes+, whether it +destructive+ly removes something, whether it is
        # +interactive+ (it needs a terminal, so a client shows it as a command to copy and does not run it) and the
        # +states+ of a service it is offered in (empty for a verb of the whole workspace). What a verb takes is one of
        # {TAKES}: a service that is cloned (+"app"+), a capability the stack runs (+"capability"+, by its Compose
        # service or by what it provides), one the workspace lists, cloned or not (+"service"+), a profile, the remote
        # of a repository (+"remote"+), the name of a new service (+"name"+), or nothing (nil).
        #
        # A change to the shape of {to_h} bumps {SCHEMA_VERSION}; a new key or a new verb does not.
        module NodeCatalogue
          LIVE = %w[running starting unhealthy].freeze
          # The version of the shape of {to_h}.
          SCHEMA_VERSION = 1
          # The states of a node: +running+, +starting+ (it runs and its health check has not passed yet),
          # +unhealthy+ (its health check fails), +stopped+ (its container exists and does not run) and +missing+ (the
          # stack has no container for it).
          STATES = %w[running starting unhealthy stopped missing].freeze
          # What a verb may take.
          TAKES = %w[app capability service profile remote name].freeze

          # A verb of the catalogue.
          Verb = Data.define(:id, :words, :takes, :destructive, :states, :interactive) do
            def initialize(interactive: nil, **attributes) = super(interactive: interactive == true, **attributes)
          end

          VERBS = [
            Verb.new(id: "up", words: %w[up], takes: nil, destructive: false, states: []),
            Verb.new(id: "down", words: %w[down], takes: nil, destructive: false, states: []),
            Verb.new(id: "down_remove", words: %w[down --remove], takes: nil, destructive: true, states: []),
            Verb.new(id: "restart", words: %w[restart], takes: nil, destructive: false, states: []),
            Verb.new(id: "plan", words: %w[plan], takes: nil, destructive: false, states: []),
            Verb.new(id: "sync", words: %w[sync], takes: nil, destructive: false, states: []),
            Verb.new(id: "doctor", words: %w[doctor], takes: nil, destructive: false, states: []),
            Verb.new(id: "profile", words: %w[profile], takes: "profile", destructive: true, states: []),
            Verb.new(id: "app_up", words: %w[up], takes: "app", destructive: false, states: %w[stopped missing]),
            Verb.new(id: "app_down", words: %w[down], takes: "app", destructive: false, states: LIVE),
            Verb.new(
              id: "app_restart", words: %w[restart], takes: "app", destructive: false, states: [*LIVE, "stopped"],
            ),
            Verb.new(id: "app_rebuild", words: %w[rebuild], takes: "app", destructive: false, states: LIVE),
            Verb.new(id: "app_logs", words: %w[logs], takes: "app", destructive: false, states: LIVE),
            Verb.new(id: "capability_up", words: %w[up], takes: "capability", destructive: false,
              states: %w[stopped missing]),
            Verb.new(id: "capability_down", words: %w[down], takes: "capability", destructive: false, states: LIVE),
            Verb.new(
              id: "capability_restart", words: %w[restart], takes: "capability", destructive: false,
              states: [*LIVE, "stopped"]
            ),
            Verb.new(id: "capability_logs", words: %w[logs], takes: "capability", destructive: false, states: LIVE),
            Verb.new(
              id: "app_shell", words: %w[shell], takes: "app", destructive: false, states: LIVE, interactive: true,
            ),
            Verb.new(
              id: "app_test", words: %w[test], takes: "app", destructive: false, states: LIVE, interactive: true,
            ),
            Verb.new(
              id: "app_debug", words: %w[debug], takes: "app", destructive: false, states: LIVE, interactive: true,
            ),
            Verb.new(id: "add_remote", words: %w[add], takes: "remote", destructive: false, states: []),
            Verb.new(id: "add_new", words: %w[add], takes: "name", destructive: false, states: []),
            Verb.new(id: "add_new_dry_run", words: %w[add --dry-run], takes: "name", destructive: false, states: []),
            Verb.new(id: "remove", words: %w[remove], takes: "service", destructive: false, states: []),
            Verb.new(
              id: "remove_delete", words: %w[remove --delete --yes], takes: "service", destructive: true, states: [],
            ),
          ].freeze

          module_function

          # @return [Hash] the catalogue as plain data: +schema_version+, +states+, +takes+ and +verbs+
          def to_h
            { schema_version: SCHEMA_VERSION, states: STATES, takes: TAKES, verbs: VERBS.map(&:to_h) }
          end

          # @return [String] {to_h} as JSON
          def json = JSON.generate(to_h)

          # @param container [Hash] a container as +compose ps --format json+ lists it
          # @return [String] its state: +unhealthy+ or +starting+ when its health check says so, else +running+ or
          #   +stopped+
          def state_of(container)
            health = container["Health"]
            return health if %w[unhealthy starting].include?(health)

            container["State"] == "running" ? "running" : "stopped"
          end
        end
      end
    end
  end
end
