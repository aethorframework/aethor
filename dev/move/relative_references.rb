# frozen_string_literal: true

module Dev
  class Move
    # References to a renamed constant written relative to a namespace (`Repos::CloneRepos` inside
    # `module Interactors`), which a text rename cannot resolve without knowing the nesting it is read in.
    # They are listed for a person to fix; `dev/load_every_file.rb` fails on the ones that break loading.
    class RelativeReferences
      SOURCES = %w[lib spec].freeze

      # @param root [String] repository root
      # @param renames [Hash{String => String}] old constant => new constant
      class << self
        # The last two segments, which a reference inside the parent namespace spells. A constant of two
        # segments needs no check: the text rename already matches it.
        #
        # @param constant [String]
        # @return [Regexp, nil]
        def tail(constant)
          parts = constant.split("::")
          return if parts.size < 3

          /(?<![\w:])#{Regexp.escape(parts.last(2).join("::"))}(?!\w)/
        end
      end

      def initialize(root, renames)
        @root = root
        @tails = renames.keys.filter_map { |old| self.class.tail(old) }.uniq
      end

      # @return [Array<String>] one warning per line that names a tail
      def warnings
        return [] if @tails.empty?

        files.flat_map { |file| warnings_in(file) }
      end

      private

      def files
        SOURCES.flat_map { |dir| Dir.glob(File.join(@root, dir, "**", "*.rb")) }.sort
      end

      def warnings_in(file)
        relative = file.delete_prefix("#{@root}/")
        File.foreach(file).with_index(1).filter_map do |line, number|
          "relative reference, check it: #{relative}:#{number}" if names_tail?(line)
        end
      end

      def names_tail?(line)
        @tails.any? { |tail| line.match?(tail) }
      end
    end
  end
end
