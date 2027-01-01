# frozen_string_literal: true

require "i18n"
require_relative "../../support/kit"
require_relative "paint"
require_relative "status_row"
require_relative "status_table"

module Aethor
  module Presenters
    module Local
      # One frame of +aethor status+: a header (the title with the workspace and its profile, then the host's and the
      # workspace's addresses), a table for the host and one for the workspace ({StatusTable}), and a line for each
      # problem with the command that fixes it, a blank line between them.
      class StatusFrame
        SCOPE = "presenters.local.status_frame"
        LABEL_WIDTH = 12

        # What the header says: the workspace and its profile, and the addresses (nil when there is none).
        Header = Data.define(:workspace, :profile, :host_url, :workspace_url) do
          # @param paint [Paint]
          # @return [Array<String>] the title, then a labelled line for each address
          def lines(paint)
            words = AethorKit::Logo::Words
            title = "#{words.title}#{words.muted(" · #{workspace} · #{profile}")}"
            [
              title,
              *StatusFrame.labelled(:host, host_url, paint),
              *StatusFrame.labelled(:workspace, workspace_url, paint),
            ]
          end
        end

        # A table: +:host+ or +:workspace+, and its rows.
        Section = Data.define(:scope, :rows)

        # Something that needs a command: its state word, what it is, and the command (nil when there is none).
        Problem = Data.define(:state, :text, :command) do
          class << self
            # @param report [Aethor::Extensions::TargetReport] a target that is not healthy
            # @return [Problem] its state, its summary and the command it names as its fix
            def of(report) = new(state: report.state, text: report.summary, command: report.view.fix)
          end

          # @param paint [Paint]
          # @return [String] the state in the label column, then what it is and, in Aether, the command to run
          def line(paint)
            label = paint.call(state.to_s.rjust(LABEL_WIDTH), :error)
            "#{label}  #{said(paint)}"
          end

          private

          def said(paint)
            return text unless command

            I18n.t("#{SCOPE}.problem", text: text.delete_suffix("."), command: paint.call(command, :accent, :bold))
          end
        end

        # How the frame is shown: the shell that colors it, the columns of the terminal (nil when it does not say)
        # and the titles of the columns after the first.
        View = Data.define(:shell, :width, :titles)

        class << self
          # @param label [Symbol] +:host+ or +:workspace+
          # @param url [String, nil]
          # @param paint [Paint]
          # @return [Array<String>] the label in the label column and the URL in Aether; none without a URL
          def labelled(label, url, paint)
            return [] unless url

            ["#{I18n.t("#{SCOPE}.#{label}").rjust(LABEL_WIDTH)}  #{paint.call(url, :accent, :bold)}"]
          end
        end

        # @param header [Header]
        # @param sections [Array<Section>] the tables; one without rows is left out
        # @param problems [Array<Problem>]
        # @param view [View]
        def initialize(header:, sections:, problems:, view:)
          @parts = Parts.new(header:, sections: sections.reject { |section| section.rows.empty? }, problems:)
          @view = view
        end

        # @return [Array<String>] the lines of the frame, a blank line between its parts
        def lines
          paint = Paint.new(@view.shell)
          parts = [@parts.header.lines(paint), *tables, @parts.problems.map { |problem| problem.line(paint) }]
          parts.reject(&:empty?).flat_map { |part| [*part, ""] }[0...-1]
        end

        # The header, the tables and the problems of the frame.
        Parts = Data.define(:header, :sections, :problems)
        private_constant :Parts

        private

        def tables
          sections = @parts.sections
          table = StatusTable.new(sections.flat_map(&:rows), @view.titles, @view)
          sections.map { |section| table.lines(section.scope, section.rows) }
        end
      end
    end
  end
end
