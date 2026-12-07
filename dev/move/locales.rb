# frozen_string_literal: true

module Dev
  class Move
    # Re-nests the keys of the moved locale files.
    #
    # A locale file nests its keys by the path of the code it serves (`pipeline.lock.comparator`), so a
    # moved file must change those keys too. The edit is textual, to keep comments and quoting, and
    # applies only when the old path is the only chain of keys at its levels. Anything else is reported.
    class Locales
      # One line of a YAML file, read for its indentation and key.
      class Line
        # @param text [String]
        def initialize(text)
          @text = text
          @body = text.lstrip
          @stripped = text.strip
        end

        # @param limit [Integer] the deepest level that counts
        # @return [Array(Integer, String), nil] level and key, or nil for blank, comment and deeper lines
        def key_within(limit)
          return if @stripped.empty? || @body.start_with?("#") || depth > limit

          [depth, @stripped.delete_suffix(":")]
        end

        # @param offset [Integer] spaces to add, or to remove when negative
        # @return [String]
        def shifted(offset)
          return @text if @stripped.empty? || offset.zero?

          offset.positive? ? "#{" " * offset}#{@text}" : @text.sub(/\A {#{-offset}}/, "")
        end

        private

        def depth
          (@text.size - @body.size) / 2
        end
      end

      # @param root [String] repository root
      # @param from [Array<String>] old key path, e.g. %w[pipeline lock]
      # @param to [Array<String>] new key path
      def initialize(root:, from:, to:)
        @root = root
        @from = from
        @to = to
      end

      # @param entries [Array<Entry>] moved locale files
      # @return [Array(Integer, Array<String>)] how many files were re-nested, and a warning for each other
      def renest_files(entries)
        done, skipped = entries.map(&:to).partition { |path| renest_file(path) }
        [done.size, skipped.map { |path| "locale keys not re-nested, edit by hand: #{path}" }]
      end

      # @param text [String] content of a locale file
      # @return [String, nil] the re-nested content, or nil when the file does not start with the old path
      def renest(text)
        lines = text.lines
        return unless chain?(lines)

        [lines.first, *header, *lines.drop(1 + @from.size).map { |line| Line.new(line).shifted(offset) }].join
      end

      private

      def renest_file(relative)
        path = File.join(@root, relative)
        updated = renest(File.read(path))
        return false unless updated

        File.write(path, updated)
        true
      end

      def chain?(lines)
        lines.first.to_s.strip == "en:" && levels(lines) == expected
      end

      def levels(lines)
        lines.drop(1).filter_map { |line| Line.new(line).key_within(@from.size) }
      end

      def expected
        @from.each_with_index.map { |key, depth| [depth + 1, key] }
      end

      def header
        @to.each_with_index.map { |key, depth| "#{"  " * (depth + 1)}#{key}:\n" }
      end

      def offset
        2 * (@to.size - @from.size)
      end
    end
  end
end
