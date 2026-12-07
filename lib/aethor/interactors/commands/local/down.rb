# frozen_string_literal: true

require_relative "../../steps/stack/action"

module Aethor
  module Interactors
    module Commands
      module Local
        # Stops the local compose stack or a single service (`aethor down`).
        class Down < ::Aethor::Interactors::Steps::Stack::Action
          ACTION = :stop
          SCOPE = "interactors.commands.local.down"

          private

          def invoke
            Pipeline::Runtime::PlatformStack.stop(service: service)
          end

          def start_message
            service ? translate(:service_spinner, service: service) : translate(:spinner)
          end
        end
      end
    end
  end
end
