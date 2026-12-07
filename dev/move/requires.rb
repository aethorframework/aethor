# frozen_string_literal: true

require_relative "paths"

module Dev
  class Move
    # Points `require_relative` and `require "aethor/..."` at the new place of the files that moved.
    #
    # Runs after the files moved. A moved file is read at its new place, but its requires are resolved
    # from its old place, because that is where they were written.
    class Requires
      SOURCES = %w[lib spec dev script bin].freeze

      # Where each moved Ruby file was and is.
      class Moves
        # @param entries [Array<Entry>]
        def initialize(entries)
          @moved = entries.select(&:ruby?).to_h(&:pair)
        end

        # @param old [String] a path before the move
        # @return [String] the same path after the move, or +old+ when it did not move
        def destination(old)
          @moved.fetch(old, old)
        end

        # @param current [String] a path after the move
        # @return [String] the same file before the move
        def origin(current)
          @moved.key(current) || current
        end

        # @param current [String] a path after the move
        # @return [Boolean] whether the file got there by a move
        def moved?(current)
          @moved.value?(current)
        end

        # @param old [String] a path before the move
        # @return [Boolean] whether the file moved away from it
        def moved_from?(old)
          @moved.key?(old)
        end

        # @param path [String] what an `aethor/...` require names
        # @return [String, nil] the same, after the move, or nil when its file did not move
        def required_as(path)
          old = "lib/#{path}.rb"
          return unless moved_from?(old)

          destination(old).delete_prefix("lib/").delete_suffix(".rb")
        end
      end

      # One Ruby file whose requires may need a new path.
      class Source
        RELATIVE = /(require_relative\s+)(["'])([^"']+)\2/
        ABSOLUTE = %r{(?<![\w.])(require\s+)(["'])(aethor/[^"']+)\2}

        class << self
          # @param path [String]
          # @return [Boolean] whether the file is Ruby, including scripts without an extension
          def ruby?(path)
            File.file?(path) && (path.end_with?(".rb") ||
              File.read(path, 40).to_s.start_with?("#!/usr/bin/env ruby"))
          end
        end

        # @param path [String] absolute path
        # @param root [String] repository root
        # @param moves [Moves]
        def initialize(path:, root:, moves:)
          @path = path
          @current = path.delete_prefix("#{root}/")
          @moves = moves
        end

        # @return [Boolean] whether the file changed
        def rewrite
          before = File.read(@path)
          after = updated(before)
          return false if after == before

          File.write(@path, after)
          true
        end

        private

        def updated(source)
          source.gsub(RELATIVE) { |text| relative_require(text) }.gsub(ABSOLUTE) { |text| absolute_require(text) }
        end

        def relative_require(text)
          prefix, quote, path = RELATIVE.match(text).captures
          origin = @moves.origin(@current)
          target = Paths.resolve(origin, path)
          return text unless @moves.moved?(@current) || @moves.moved_from?(target)

          "#{prefix}#{quote}#{Paths.relative(@current, @moves.destination(target))}#{quote}"
        end

        def absolute_require(text)
          prefix, quote, path = ABSOLUTE.match(text).captures
          moved = @moves.required_as(path)
          moved ? "#{prefix}#{quote}#{moved}#{quote}" : text
        end
      end

      # @param root [String] repository root
      # @param entries [Array<Entry>] the files that moved
      def initialize(root:, entries:)
        @root = root
        @moves = Moves.new(entries)
      end

      # @return [Integer] how many files had at least one require changed
      def rewrite
        ruby_files.count { |path| Source.new(path:, root: @root, moves: @moves).rewrite }
      end

      private

      def ruby_files
        patterns = SOURCES.map { |dir| File.join(@root, dir, "**", "*") } + [File.join(@root, "{Rakefile,*.gemspec}")]
        patterns.flat_map { |pattern| Dir.glob(pattern) }.select { |path| Source.ruby?(path) }.uniq
      end
    end
  end
end
