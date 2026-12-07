# frozen_string_literal: true

require "pathname"

require_relative "../rendering/schema"

module Aethor
  module Pipeline
    module Runtime
      # Constants for the runtime adapter framework.
      module Schema
        # Compose command tuning.
        module Compose
          # Max seconds for `compose up --wait` (services running|healthy).
          COMPOSE_UP_WAIT_TIMEOUT_SECONDS = 180

          # Non-verbose SoftStart / `aethor up`: suppress compose progress spam.
          COMPOSE_QUIET_PROGRESS = %w[--progress quiet].freeze
          COMPOSE_QUIET_UP_FLAGS = %w[--quiet-pull --quiet-build].freeze
          COMPOSE_QUIET_ACTIONS = %i[up build].freeze
        end

        include Compose


        ACTIONS = %i[up down stop restart build purge remove].freeze
        ARTIFACT_DOCKER_COMPOSE = :docker_compose

        # `purge` argv keyed by whether volumes are removed.
        COMPOSE_PURGE_ARGV = {
          keep: %w[down --rmi local].freeze,
          remove: %w[down --rmi all --volumes].freeze,
        }.freeze
      end
    end
  end
end
