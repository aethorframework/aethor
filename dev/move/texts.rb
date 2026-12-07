# frozen_string_literal: true

module Dev
  class Move
    # Text rewrites that follow a move: renamed constants and the dotted I18n scopes of moved files.
    class Texts
      # dev/ is left out: its comments use lib constants as examples, and it reads none.
      SOURCES = %w[lib spec script bin].freeze

      # One substitution.
      Rule = Data.define(:pattern, :replacement) do
        class << self
          # A constant as a whole word, alone or inside a longer path such as `::Aethor::Pipeline::Lock`.
          def constant(from, to)
            new(/(?<!\w)#{Regexp.escape(from)}(?!\w)/, to)
          end

          # A dotted scope at the start of a string literal, such as "pipeline.pack.errors".
          def scope(from, to)
            new(/(?<=["'])#{Regexp.escape(from)}(?=[."'])/, to)
          end
        end

        # @param text [String]
        # @return [String]
        def apply(text)
          text.gsub(pattern, replacement)
        end
      end

      # @param root [String] repository root
      # @param constants [Hash{String => String}] old constant => new constant
      # @param scopes [Hash{String => String}] old dotted scope => new dotted scope
      def initialize(root:, constants:, scopes:)
        @root = root
        @rules = constants.map { |from, to| Rule.constant(from, to) } + scopes.map { |from, to| Rule.scope(from, to) }
      end

      # @return [Integer] how many files changed
      def rewrite
        return 0 if @rules.empty?

        ruby_files.count { |path| rewrite_file(path) }
      end

      private

      def ruby_files
        SOURCES.flat_map { |dir| Dir.glob(File.join(@root, dir, "**", "*.rb")) }
      end

      def apply(text)
        @rules.reduce(text) { |current, rule| rule.apply(current) }
      end

      def rewrite_file(path)
        before = File.read(path)
        after = apply(before)
        return false if after == before

        File.write(path, after)
        true
      end
    end
  end
end
