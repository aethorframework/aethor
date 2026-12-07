# frozen_string_literal: true

module Dev
  module DeadCode
    # The text of the report: a heading, one section per kind of candidate, and the stale keep entries.
    class Markdown
      TITLES = {
        file: "Files no command ran",
        method: "Methods with no caller in lib/",
        constant: "Constants named nowhere in lib/",
        locale_key: "Locale keys no file of lib/ reaches",
        asset: "Packaged files nothing names",
      }.freeze

      # One titled list; empty when it has no items.
      Section = Data.define(:title, :items) do
        # @return [Array<String>]
        def lines
          items.empty? ? [] : ["## #{title} (#{items.size})", "", *items, ""]
        end
      end

      # @param open [Array<Candidate>] candidates no keep entry covers
      # @param stale [Array<Keep::Entry>] keep entries that covered nothing
      def initialize(open, stale)
        @open = open
        @stale = stale
      end

      # @return [String]
      def to_s
        heading = ["# Dead code report", "", "Candidates not covered by `dev/dead_code/keep.yml`: #{@open.size}.", ""]
        "#{[*heading, *sections.flat_map(&:lines)].join("\n")}\n"
      end

      private

      def sections
        [*TITLES.map { |kind, title| Section.new(title:, items: items(kind)) }, stale_section]
      end

      def items(kind)
        @open.select { |candidate| candidate.kind == kind }.map(&:to_s)
      end

      def stale_section
        Section.new(title: "Keep entries that matched nothing", items: @stale.map(&:to_s))
      end
    end
  end
end
