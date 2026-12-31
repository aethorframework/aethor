# frozen_string_literal: true

require "i18n"
require_relative "status_frame"

module Aethor
  module Presenters
    module Local
      # The problems of a frame of +aethor status+, each with the command that fixes it: the render when it is behind
      # what it is made from, each container behind the render, then each target that is not healthy.
      class StatusProblems
        SCOPE = "presenters.local.status_problems"
        UP = "aethor up"

        class << self
          # @param text [String]
          # @return [StatusFrame::Problem] something behind its source, which +aethor up+ brings up to date
          def outdated(text) = StatusFrame::Problem.new(state: :outdated, text:, command: UP)
        end

        # @param source [StatusSections::Source]
        def initialize(source)
          @source = source
        end

        # @return [Array<StatusFrame::Problem>]
        def all = [*render, *containers, *targets]

        private

        def render
          moved = @source.moved
          moved.empty? ? [] : [outdated(:render, inputs: moved.join(", "))]
        end

        def containers = @source.drifted.map { |service| outdated(:drifted, service:) }

        def targets
          @source.targets.reject { |_, report| report.healthy }.map { |_, report| StatusFrame::Problem.of(report) }
        end

        def outdated(key, **values) = self.class.outdated(I18n.t("#{SCOPE}.#{key}", **values))
      end
    end
  end
end
