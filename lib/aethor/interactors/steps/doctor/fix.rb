# frozen_string_literal: true

require_relative "../../../pipeline/runtime/platform_stack"
require_relative "../../../pipeline/doctor/repair"
require_relative "../../../pipeline/product_root"
require_relative "../workstation/fix"
require_relative "../../concerns/holds_workspace_lock"
require_relative "report"

module Aethor
  module Interactors
    module Steps
      module Doctor
        # `aethor doctor --fix`: the report, then the repairs it found for this machine
        # ({Pipeline::Doctor::Repair}), offered with one question; once applied, the report again, with
        # only what is left to do. The repairs run holding the workspace lock, after the question. +--yes+
        # accepts without asking; without a terminal and without +--yes+ it lists them and stops.
        class Fix < Report
          include Interactors::Concerns::HoldsWorkspaceLock

          Repair = Pipeline::Doctor::Repair

          # The notes that close a fix that applied nothing.
          module Notes
            module_function

            # @param skipped [Array<Symbol>]
            # @return [Array(Symbol, Hash)] the note that names the repairs only a terminal can run
            def terminal(skipped)
              [:needs_terminal, { purposes: Repair.purposes(skipped) }]
            end

            # @param skipped [Array<Symbol>]
            # @return [Array] what an unattended fix says: how to apply them, and what needs a terminal
            def unattended(skipped)
              [:run_with_yes, *([terminal(skipped)] unless skipped.empty?)]
            end
          end

          def call
            report = run_report
            return close(report, report.next_steps) unless Pipeline::ProductRoot.pack?

            found = report.repairs
            return close(report, report.manual_steps, [:nothing_to_fix]) if found.empty?

            offer(report, found)
          end

          private

          def offer(report, found)
            repairs = applicable(found)
            skipped = found - repairs
            return close(report, report.manual_steps, [Notes.terminal(skipped)]) if repairs.empty?

            presenter.repairs(repairs)
            answer(report, repairs, skipped)
          end

          def answer(report, repairs, skipped)
            case consent.apply_repairs
            when :accepted then repair(repairs)
            when :declined then close(report, report.next_steps, [:nothing_changed])
            else close(report, report.manual_steps, Notes.unattended(skipped))
            end
          end

          # Without a terminal, the OS cannot ask for the password that trusts the CA, and on macOS
          # starting the engine opens a desktop application, so neither is offered.
          def applicable(repairs)
            return repairs if consent.interactive?

            skipped = [:trust_ca]
            skipped << :start_engine unless Pipeline::Runtime::PlatformStack.engine.non_interactive_start?
            repairs - skipped
          end

          def repair(repairs)
            context.repairs = repairs
            presenter.framed { fix_machine }
            report = run_report
            close(report, report.next_steps)
          end

          def fix_machine = holding_workspace(workspace_claims.definition) { Steps::Workstation::Fix.call!(context) }

          # @param steps [Array<Pipeline::Doctor::NextStep>] the next steps to list
          # @param notes [Array<Symbol, Array(Symbol, Hash)>] what to say before the summary
          def close(report, steps, notes = [])
            notes.each { |key, values| presenter.fix_note(key, **values.to_h) }
            presenter.summary(report, steps)
            context.fail! unless report.healthy?
          end
        end
      end
    end
  end
end
