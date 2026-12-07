# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/doctor/engine"
require_relative "../../../presenters/doctor"
require_relative "../../../support/verbosity"

module Aethor
  module Interactors
    module Steps
      module Doctor
        # Runs the checks and prints the report: the sections, the counts and the next steps. With
        # +-v+, each check prints its line as it ends.
        class Report < ::Aethor::Interactors::Base
          def call
            report = run_report
            presenter.summary(report)
            context.fail! unless report.healthy?
          end

          private

          def presenter
            @presenter ||= presenter_class.new(shell)
          end

          def presenter_class
            verbose? || Support::Verbosity.enabled? ? Presenters::Doctor::Verbose : Presenters::Doctor
          end

          # @return [Pipeline::Doctor::Report] after printing its sections
          def run_report
            Pipeline::Doctor::Engine.run(presenter).tap { |report| presenter.sections(report) }
          end
        end
      end
    end
  end
end
