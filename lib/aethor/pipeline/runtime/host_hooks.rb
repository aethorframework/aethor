# frozen_string_literal: true

require_relative "engine_result"

module Aethor
  module Pipeline
    module Runtime
      # What a runtime adapter knows of the host beyond running Compose: its engine (how aethor makes it answer),
      # the socket the ingress mounts, the build caches it prunes, the Compose file names it reads, and where it
      # pulls images. Extended by {Adapter}; the defaults suit a runtime aethor neither installs nor starts.
      module HostHooks
        # The Compose file names of the Compose specification.
        COMPOSE_FILES = %w[compose.yaml compose.yml].freeze

        # An engine aethor does not install or start: it only says whether the runtime answers.
        PassiveEngine = Data.define(:runtime) do
          # Takes +start:+ like any engine, and ignores it: there is nothing aethor can start.
          #
          # @return [EngineResult]
          def ensure_engine(**)
            probe = availability
            EngineResult.new(status: probe.available? ? :ok : :skipped, probe:)
          end

          # @return [AvailabilityResult]
          def availability = runtime.availability

          # @return [Boolean] false: aethor never asks to start it
          def consent_needed? = false

          # @return [nil] aethor never asks to start it
          def start_question = nil

          # @return [Boolean] false: aethor never starts it
          def unattended_start? = false

          # @return [Boolean]
          def non_interactive_start? = false

          # @return [String]
          def prompt_message = ""

          # @param _probe [AvailabilityResult]
          # @return [Boolean]
          def permission_denied?(_probe) = false

          # @return [nil] no guidance for the access to its socket
          def socket_guidance = nil
        end

        # @return [#ensure_engine, #availability, #consent_needed?, #start_question, #unattended_start?,
        #   #non_interactive_start?, #prompt_message, #permission_denied?, #socket_guidance]
        def engine
          PassiveEngine.new(runtime: self)
        end

        # @return [String, nil] the socket of the engine for the ingress to mount, or nil to keep the Compose file's
        def socket = nil

        # @return [Symbol] +:pruned+, +:failed+ or +:skipped+
        def prune_build_cache = :skipped

        # @return [Symbol] +:pruned+, +:failed+ or +:skipped+
        def prune_build_history = :skipped

        # @return [Array<String>] the Compose file names it reads in a service's checkout, in order
        def compose_files = COMPOSE_FILES

        # @param _artifact_path [String, Pathname] a Compose file
        # @return [Hash{String => String}, nil] the hash of each service's configuration, as the runtime labels the
        #   containers it creates from it; nil when it cannot say, so drift is not checked
        def config_hashes(_artifact_path) = nil

        # @return [String, nil] the label of a container that holds the hash of the configuration it was created from;
        #   nil when the runtime has none
        def config_hash_label = nil

        # @return [ImageRegistry, nil] where it pulls an image whose name has no registry
        def image_registry = nil

        # @return [String] its name for people
        def display_name = runtime_id.to_s.capitalize
      end
    end
  end
end
