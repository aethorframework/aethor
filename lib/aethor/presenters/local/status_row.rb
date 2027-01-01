# frozen_string_literal: true

require "i18n"
require_relative "stack_container"

module Aethor
  module Presenters
    module Local
      # One row of a table of +aethor status+: a container of the stack, a service of the workspace that has no
      # container yet, or a target an extension adds. Its led says its state at a glance (+:ok+, +:warning+, +:error+
      # or +:off+); its +cells+ are the text under each column title (+STATUS+, +IMAGE+, +PORTS+ and, with +-v+,
      # +NAME+, +COMMAND+ and +CREATED+).
      class StatusRow < Data.define(:name, :led, :cells)
        LEDS = { ok: "●", warning: "●", error: "●", off: "○" }.freeze
        # The role of the palette that paints a led and the status beside it.
        ROLES = { ok: :ok, warning: :warning, error: :error, off: :muted }.freeze
        SCOPE = "presenters.local.status_row"

        class << self
          # @param container [StackContainer]
          # @param titles [Array<String>] the columns after the first
          # @return [StatusRow]
          def of_container(container, titles)
            new(name: container.service, led: container.led, cells: titles.zip(container.cells(titles)).to_h)
          end

          # @param name [String] a service of the workspace or of its stack
          # @param titles [Array<String>]
          # @return [StatusRow] a service with no container: off, and a dash under each column
          def not_created(name, titles)
            cells = dashes(titles).merge("STATUS" => I18n.t("#{SCOPE}.not_created"))
            new(name:, led: :off, cells:)
          end

          # @param name [String] the target's name
          # @param report [Aethor::Extensions::TargetReport]
          # @param titles [Array<String>]
          # @return [StatusRow] a target with no Compose service, from the cells it gives
          def of_target(name, report, titles)
            given = target_cells(report).compact
            new(name:, led: report.healthy ? :ok : :error, cells: dashes(titles).merge(given.slice(*titles)))
          end

          private

          def dashes(titles) = titles.to_h { |title| [title, I18n.t("#{SCOPE}.none")] }

          # @return [Hash{String => String, nil}] what a target says under each column
          def target_cells(report)
            view = report.view
            image = view.image
            {
              "STATUS" => view.uptime || report.summary,
              "IMAGE" => image == :process ? I18n.t("#{SCOPE}.process") : image,
              "PORTS" => view.ports,
            }
          end
        end

        # @param report [Aethor::Extensions::TargetReport] a target whose Compose service this row is
        # @return [StatusRow] the row with the target's state after its status, and its led red when it is not healthy
        def with_target(report)
          status = "#{cells.fetch('STATUS')} · #{report.state}"
          with(led: report.healthy ? led : :error, cells: cells.merge("STATUS" => status))
        end

        # @param reports [Hash{String => Aethor::Extensions::TargetReport}] the workspace's targets, by Compose service
        # @return [StatusRow] merged with the target of its service ({#with_target}), or as it is when it has none
        def merged(reports)
          report = reports[name]
          report ? with_target(report) : self
        end

        # @return [String] the led and the name, the first cell of its line
        def label = "#{LEDS.fetch(led)} #{name}"

        # @return [Symbol] the role of the palette of its led and of its status
        def role = ROLES.fetch(led)

        # @param titles [Array<String>]
        # @return [Array<String>] its cells under +titles+, blank where it has none
        def values(titles) = titles.map { |title| cells.fetch(title, "") }

        # @param titles [Array<String>]
        # @return [Array<String>] its line as the grid sizes it: its label, then its cells
        def grid_cells(titles) = [label, *values(titles)]
      end
    end
  end
end
