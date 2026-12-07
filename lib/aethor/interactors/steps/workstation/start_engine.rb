# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/docker_engine_ensure"

module Aethor
  module Interactors
    module Steps
      module Workstation
        # Starts the container engine (+context.start_engine+) when no host tool had to be installed first,
        # since {InstallTools} already does it after installing.
        class StartEngine < Base
          include Interactors::Concerns::DockerEngineEnsure

          def call
            ensure_docker_engine!
          end
        end
      end
    end
  end
end
