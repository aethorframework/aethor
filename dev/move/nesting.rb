# frozen_string_literal: true

require_relative "paths"

module Dev
  class Move
    # Rewrites the `module`/`class` nesting of a moved file so it spells its new path.
    #
    # A file under lib/ declares the constant its path spells (`lib/aethor/interactors/repos/clone_repos.rb`
    # declares `Aethor::Interactors::Repos::CloneRepos`). When it moves, the nesting is rebuilt for the new
    # path: the outer modules are replaced, the body is re-indented by the change in depth, and the closing
    # `end`s follow. The line that declares the file's constant keeps its superclass
    # (`class CloneRepos < Base`) and the comment above it.
    #
    # It only handles the usual shape: one chain of `module`/`class` lines, two spaces deeper each, the
    # file's constant last, closed by that many `end`s at the bottom. Anything else is left alone.
    class Nesting
      DECLARATION = /\A(\s*)(module|class)\s+([A-Z]\w*)(.*)\z/m

      # What rewriting the moved files did.
      Outcome = Data.define(:renames, :warnings)

      # One moved Ruby file of lib/.
      class MovedFile
        # @param root [String] repository root
        # @param entry [Entry]
        def initialize(root, entry)
          @relative = entry.to
          @path = File.join(root, @relative)
          @from = Paths.constant(entry.from)
          @to = Paths.constant(@relative)
        end

        # @return [Boolean] whether the nesting was rewritten
        def rewrite
          updated = Nesting.new(from: @from.split("::"), to: @to.split("::")).rewrite(File.read(@path))
          return false unless updated

          File.write(@path, updated)
          true
        end

        # @return [Array(String, String)] the constant rename, without the +Aethor::+ prefix so references
        #   that omit it match too
        def rename
          [@from, @to].map { |constant| constant.delete_prefix("Aethor::") }
        end

        # @return [String]
        def warning
          "nesting not rewritten, edit by hand: #{@relative}"
        end
      end

      # Where the chain of declarations sits in a source.
      class Layout
        COMMENT_OR_BLANK = /\A\s*(?:#.*)?\s*\z/

        # @param lines [Array<String>]
        # @param names [Array<String>] the constant the chain must spell
        def initialize(lines, names)
          @lines = lines
          @names = names
          @indexes = find_chain
        end

        # @return [Boolean] whether the source has the usual shape
        def usual?
          @indexes.size == @names.size && contiguous? && closed?
        end

        # @return [Array<String>] the lines above the chain
        def prefix
          @lines[0...@indexes.first]
        end

        # @return [String] the line that declares the file's constant
        def declaration
          @lines[@indexes.last]
        end

        # @return [Array<String>] +module+ or +class+ for each level of the chain, outermost first
        def keywords
          @indexes.map { |index| DECLARATION.match(@lines[index])[2] }
        end

        # @return [Array<String>] the comment lines right above the declaration, without indentation
        def comment
          last = @indexes.last
          start = last
          start -= 1 while start > @indexes[-2].to_i + 1 && @lines[start - 1].strip.start_with?("#")
          @lines[start...last].map(&:lstrip)
        end

        # @return [Array<String>] the lines between the declaration and the closing ends
        def body
          @lines[(@indexes.last + 1)...(@lines.size - trailing)]
        end

        private

        def find_chain
          @lines.each_with_index.each_with_object([]) do |(line, index), found|
            depth = found.size
            break found if depth == @names.size

            found << index if declares?(line, depth)
          end
        end

        def declares?(line, depth)
          indent, _keyword, name = DECLARATION.match(line)&.captures
          name == @names[depth] && indent.to_s.size == 2 * depth
        end

        # Only comments and blank lines may sit between two levels of the chain; anything else (a
        # +Data.define+ the file later reopens as a class) would be lost by the rewrite.
        def contiguous?
          @indexes.each_cons(2).all? { |outer, inner| only_comments_between?(outer, inner) }
        end

        def only_comments_between?(outer, inner)
          @lines[(outer + 1)...inner].all? { |line| line.match?(COMMENT_OR_BLANK) }
        end

        def closed?
          ends = @lines.reverse.drop_while { |line| line.strip.empty? }.first(@names.size)
          ends.each_with_index.all? { |line, depth| line == "#{"  " * depth}end\n" }
        end

        def trailing
          @lines.reverse.take_while { |line| line.strip.empty? }.size + @names.size
        end
      end

      class << self
        # Rewrites every moved lib file whose nesting spells its old path.
        #
        # @param root [String] repository root
        # @param entries [Array<Entry>] the moved files
        # @return [Outcome] constant renames and a warning for each file left as it was
        def apply(root, entries)
          done, left = entries.select(&:lib_ruby?).map { |entry| MovedFile.new(root, entry) }.partition(&:rewrite)
          Outcome.new(renames: done.to_h(&:rename).reject { |from, to| from == to }, warnings: left.map(&:warning))
        end
      end

      # @param from [Array<String>] the old constant, e.g. %w[Aethor Interactors Repos CloneRepos]
      # @param to [Array<String>] the new constant
      def initialize(from:, to:)
        @from = from
        @to = to
        @offset = 2 * (to.size - from.size)
      end

      # @param source [String]
      # @return [String, nil] the rewritten source, or nil when its shape is not the usual one
      def rewrite(source)
        layout = Layout.new(source.lines, @from)
        return unless layout.usual?

        [*layout.prefix, *opening(layout), *shift(layout.body), *closing].join
      end

      private

      def opening(layout)
        indent = "  " * (@to.size - 1)
        [
          *outer_levels(layout.keywords),
          *layout.comment.map { |line| "#{indent}#{line}" },
          declaration(layout, indent),
        ]
      end

      # An outer level keeps its keyword when the same name sits at the same distance from the file's
      # constant in the old chain: a nested file of `class PlatformStack` reopens a class, not a module.
      def outer_levels(keywords)
        kept = kept_keywords(keywords)
        @to[0...-1].each_with_index.map do |name, depth|
          "#{"  " * depth}#{kept.fetch(depth, "module")} #{name}\n"
        end
      end

      # @return [Hash{Integer => String}] the keyword of each new depth whose name the old chain had at
      #   the same distance from the file's constant
      def kept_keywords(keywords)
        shift = @to.size - @from.size
        @from.each_index.with_object({}) do |old_depth, kept|
          depth = old_depth + shift
          kept[depth] = keywords[old_depth] if depth >= 0 && @to[depth] == @from[old_depth]
        end
      end

      def declaration(layout, indent)
        _space, keyword, _name, rest = DECLARATION.match(layout.declaration).captures
        "#{indent}#{keyword} #{@to.last}#{rest}"
      end

      def shift(body)
        return body if @offset.zero?

        body.map { |line| line.strip.empty? ? line : indent(line) }
      end

      def indent(line)
        @offset.positive? ? "#{" " * @offset}#{line}" : line.sub(/\A {0,#{-@offset}}/, "")
      end

      def closing
        (@to.size - 1).downto(0).map { |depth| "#{"  " * depth}end\n" }
      end
    end
  end
end
