# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../extensions"

module Aethor
  module Interactors
    module Steps
      module Targets
        # The summary line of every target extensions add ({Extensions::Target}), after the stack's services in
        # `aethor status`. It never fails the command: the detail (`aethor status NAME`) does.
        class Summary < ::Aethor::Interactors::Base
          def call
            Aethor::Extensions.targets.each { |target| say_status(*target.report.status_line) }
          end
        end
      end
    end
  end
end
