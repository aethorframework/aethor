# frozen_string_literal: true

require_relative "../compose_project_name"
require_relative "../engine"
require_relative "../../../support/process_runner"
require_relative "../../../adapters/runtime/docker/build_history_pruner"
require_relative "compose_inspector"
require_relative "runtime_probe"

module Aethor
  module Pipeline
    module Runtime
      class PlatformStack
        # Start / stop / restart / refresh / rebuild and cache pruning via {Aethor::Pipeline::Runtime::Engine}.
        module StackLifecycle
          ACTIONS = {
            start: :up,
            stop: :stop,
            restart: :restart,
            remove: :remove,
            down: :down,
          }.freeze
          SUCCESS_STATUSES = {
            start: :started,
            stop: :stopped,
            restart: :restarted,
            remove: :removed,
            down: :removed,
          }.freeze
          REBUILD_ACTIONS = %i[build up].freeze

          class << self
            # Re-renders the platform compose artifact (and TLS material).
            #
            # @param plan [Aethor::Pipeline::Runtime::RenderPlan] how to render (opt in to CA trust here)
            # @return [Symbol] +:refreshed+, +:failed+, or +:unavailable+
            def refresh(plan: Aethor::Pipeline::Runtime::RenderPlan::FORCED)
              RuntimeProbe.with_available_runtime do
                Aethor::Pipeline::Runtime::Engine.refresh_defaults(plan:)
                ComposeProjectName.ensure_current!
                :refreshed
              end
            rescue Aethor::Pipeline::Networking::NetworkingError, Aethor::Pipeline::Rendering::RenderError
              :failed
            end

            # @param service [String, nil]
            # @param plan [Aethor::Pipeline::Runtime::RenderPlan] +RENDERED+ skips the re-render (the caller
            #   already refreshed)
            # @return [Symbol]
            def start(service: nil, plan: Aethor::Pipeline::Runtime::RenderPlan::FORCED)
              result = execute(:start, service:, plan:)
              return :failed if result == :started && !ComposeInspector.running?

              result
            end

            # @param service [String, nil]
            # @return [Symbol]
            def stop(service: nil)
              execute(:stop, service:)
            end

            # @param service [String, nil]
            # @return [Symbol]
            def restart(service: nil)
              execute(:restart, service:)
            end

            # Stops and removes the container of one service (its volumes stay).
            #
            # @param service [String]
            # @return [Symbol] +:removed+, +:failed+, or +:unavailable+
            def remove(service:)
              execute(:remove, service:)
            end

            # Stops and removes the containers and the network of the whole stack, and the containers of
            # services it no longer has (its volumes stay).
            #
            # @return [Symbol] +:removed+, +:failed+, or +:unavailable+
            def down
              execute(:down)
            end

            # Rebuilds one Compose service (`build` then `up`) for reconcile AppWorkload.
            # Mirrors {Interactors::Commands::Local::Rebuild} provision without Thor/UI.
            #
            # @param service [String]
            # @return [Symbol] +:rebuilt+, +:failed+, +:unavailable+, or +:missing+
            def rebuild(service:)
              ComposeInspector.with_artifact { rebuild_named_service(service.to_s.strip) }
            rescue Aethor::Pipeline::Networking::NetworkingError, Aethor::Pipeline::Rendering::RenderError
              :failed
            end

            # Best-effort global BuildKit cache prune (unused cache only).
            #
            # @return [Symbol] +:pruned+, +:failed+, or +:unavailable+
            def prune_build_cache
              RuntimeProbe.with_available_runtime do
                Support::ProcessRunner.call(RuntimeProbe.runtime_name, "builder", "prune", "-f") ? :pruned : :failed
              end
            end

            # Removes Buildx history records for Aethor workspace apps only.
            #
            # @return [Symbol] +:pruned+, +:skipped+, +:failed+, or +:unavailable+
            def prune_build_history
              RuntimeProbe.with_available_runtime do
                Aethor::Adapters::Runtime::Docker::BuildHistoryPruner.prune(runtime_name: RuntimeProbe.runtime_name)
              end
            end

            private

            # @param verb [Symbol]
            # @param opts [Hash] +:service+, +:plan+
            # @return [Symbol]
            def execute(verb, **opts)
              RuntimeProbe.with_available_runtime do
                result = Aethor::Pipeline::Runtime::Engine.execute_defaults(**engine_options(verb, **opts))
                result.success ? SUCCESS_STATUSES.fetch(verb) : :failed
              end
            rescue Aethor::Pipeline::Networking::NetworkingError, Aethor::Pipeline::Rendering::RenderError
              :failed
            end

            def engine_options(verb, **opts)
              starting = verb == :start
              {
                action: ACTIONS.fetch(verb),
                services: Array(opts[:service]).compact,
                plan: starting ? opts.fetch(:plan) : Aethor::Pipeline::Runtime::RenderPlan::AUTO,
              }
            end

            # @param name [String]
            # @return [Symbol]
            def rebuild_named_service(name)
              return :failed if name.empty?

              rebuilt?([name]) ? :rebuilt : :failed
            end

            # @param services [Array<String>]
            # @return [Boolean]
            def rebuilt?(services)
              REBUILD_ACTIONS.all? do |action|
                Aethor::Pipeline::Runtime::Engine.execute_defaults(action:, services:).success
              end
            end
          end
        end
      end
    end
  end
end
