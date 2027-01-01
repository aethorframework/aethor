# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/runtime/platform_stack"
require_relative "../../concerns/compose_artifact"
require_relative "../../../presenters/local/stack_services"
require_relative "../../../presenters/local/stack_table"

module Aethor
  module Interactors
    module Steps
      module Stack
        # Prints the table of the stack (or of one of its services) for the on-disk platform artifact: what
        # +aethor status NAME+ shows, and what {Frame} falls back to when the runtime gives no JSON.
        #
        # Unlike {Steps::Stack::Start}, never renders a missing compose file. A missing
        # artifact warns and succeeds; unavailable runtime or compose failure fails.
        class Status < ::Aethor::Interactors::Base
          include Interactors::Concerns::ComposeArtifact

          SCOPE = "interactors.steps.stack.status"
          SYMBOL_HANDLERS = {
            unavailable: :fail_unavailable,
            missing: :announce_missing,
            failed: :fail_status,
          }.freeze

          def call
            handle(read_status)
          end

          private

          def service
            context.service
          end

          # The JSON of compose, which the table is built from; compose's own table when it cannot give it.
          def read_status
            outcome = Pipeline::Runtime::PlatformStack.status(service: service, output: :json)
            outcome == :failed ? Pipeline::Runtime::PlatformStack.status(service: service) : outcome
          end

          def handle(outcome)
            return print_status(outcome.last) if outcome.is_a?(Array)

            __send__(SYMBOL_HANDLERS.fetch(outcome, :fail_status))
          end

          def print_status(output)
            table = stack_table(output)
            say(table) unless table.empty?
          end

          # The table of the stack fitted to the terminal; compose's own table, painted, when it is not JSON.
          def stack_table(output)
            Presenters::Local::StackServices.render(output, table_view) ||
              Presenters::Local::StackTable.paint(output, shell: shell)
          end

          def table_view
            services = Presenters::Local::StackServices
            titles = verbose? ? services::FULL : services::BRIEF
            services::View.new(shell:, width: AethorKit::Logo::Capabilities.columns($stdout), titles:)
          end

          def fail_status
            say_status(:error, translate(:failed), :red)
            fail_reported(translate(:fail_error))
          end
        end
      end
    end
  end
end
