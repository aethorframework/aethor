# frozen_string_literal: true

require "yaml"

require_relative "line"

module Aethor
  module Support
    class YamlWriter
      STEP = 2

      # The lines of a mapping, after the line of its key (+head+, nil for the document): +from...to+.
      Span = Data.define(:lines, :head, :from, :to) do
        class << self
          # @param lines [Array<Line>]
          # @return [Span] the whole document
          def document(lines)
            new(lines:, head: nil, from: 0, to: lines.size)
          end
        end

        # @return [Integer] the indentation of the keys under the head
        def child_indent
          first = entries.first
          return lines.fetch(first).indent if first

          head ? lines.fetch(head).indent + STEP : 0
        end

        # @param name [String]
        # @return [Integer, nil] the line of +name+ among the head's keys
        def find(name)
          indent = child_indent
          entries.find do |index|
            line = lines.fetch(index)
            line.indent == indent && line.key == name
          end
        end

        # @param index [Integer] the line of a key in this span
        # @return [Span] the lines under it
        def under(index)
          start = index + 1
          Span.new(lines:, head: index, from: start, to: end_of(start, lines.fetch(index).indent))
        end

        # @param entry [Hash] one key and what goes under it
        # @return [Array<Line>] the document's lines with +entry+ written at the end of this span, set apart by a
        #   blank line when it opens a section of the document
        def with_entry(entry)
          at = insertion
          margin = " " * child_indent
          texts = YAML.dump(entry).delete_prefix("---\n").lines.map { |text| Line.new(text: "#{margin}#{text.chomp}") }
          lines.dup.insert(at, *separator(at), *texts)
        end

        # @return [Range] the lines of the head and of what is under it, up to the last one that holds content
        def block
          last = (head...to).reverse_each.find { |index| lines.fetch(index).content? }
          head..last
        end

        # @return [Boolean] whether its first entry is a list item
        def list?
          first = entries.first
          first ? lines.fetch(first).item? : false
        end

        # @return [Boolean]
        def empty? = entries.empty?

        private

        def end_of(start, indent)
          (start...to).find do |other|
            line = lines.fetch(other)
            line.content? && line.indent <= indent
          end || to
        end

        # Where a new key goes: after the last line of the span that is not blank.
        def insertion
          last = (from...to).reverse_each.find { |index| !lines.fetch(index).blank? }
          last ? last + 1 : from
        end

        def separator(at)
          return [] if head || at.zero?

          [Line.blank]
        end

        def entries
          (from...to).select { |index| lines.fetch(index).content? }
        end
      end
    end
  end
end
