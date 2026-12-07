# frozen_string_literal: true

require_relative "../../adapters/runtime/docker/docker_engine"

module Aethor
  module Interactors
    module Concerns
      # Ensures Docker engine packages + optional start before stack bring-up.
      #
      # Including classes read +context.start_engine+ (CLI-resolved).
      # Only the outcome of a start attempt is announced. An engine that is down with no start
      # asked for (+:skipped+) is explained once by the caller, which knows what it skips
      # (`SoftStart`, `aethor up`, `aethor doctor`).
      # +:permission_denied+ warns once without dumping remediation (deferred to
      # the +aethor init+ socket consent band / doctor).
      module DockerEngineEnsure
        SCOPE = "interactors.concerns.docker_engine_ensure"

        private

        # @return [Adapters::Runtime::Docker::DockerEngine::Result]
        def ensure_docker_engine!
          result = Adapters::Runtime::Docker::DockerEngine.ensure_engine(start: start_engine?)
          announce_docker_engine(result)
          result
        end

        def start_engine?
          context.start_engine == true
        end

        def announce_docker_engine(result)
          case result.status
          when :started
            say_status(:ok, I18n.t("#{SCOPE}.started"), :green)
          when :permission_denied, :failed
            say_status(:warn, result.warning_message(SCOPE), :yellow)
            result.announce_resolution_steps.each { |step| say_status(:warn, step, :yellow) }
          end
        end
      end
    end
  end
end
