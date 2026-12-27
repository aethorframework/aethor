# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/engine_ensure"

module Aethor
  module Interactors
    module Steps
      module Workstation
        # Starts the container engine (+context.start_engine+) when no host tool had to be installed first,
        # since {InstallTools} already does it after installing.
        class StartEngine < Base
          include Interactors::Concerns::EngineEnsure

          def call
            ensure_engine!
          end
        end
      end
    end
  end
end
