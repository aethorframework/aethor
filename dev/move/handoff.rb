# frozen_string_literal: true

require "fileutils"
require "yaml"

module Dev
  class Move
    # Records what moved, so an extension gem can follow mechanically.
    #
    # The file is `tmp/constant-moves.yml`, outside version control. It lists each moved Ruby file with the
    # constants it declared, and each explicit constant rename; each run appends to it.
    class Handoff
      PATH = "tmp/constant-moves.yml"

      # The constants a Ruby source declares, with their full nesting.
      class Declarations
        DECLARATION = /\A(\s*)(?:module|class)\s+([A-Z][\w:]*)/

        # @param source [String]
        def initialize(source)
          @source = source
          @stack = []
        end

        # @return [Array<String>] e.g. ["Aethor", "Aethor::Pack", "Aethor::Pack::Loader"]
        def constants
          @source.each_line.filter_map { |line| declare(line) }.uniq
        end

        private

        def declare(line)
          match = DECLARATION.match(line)
          return unless match

          nest(*match.captures)
        end

        def nest(indent, name)
          depth = indent.size
          @stack.pop while @stack.any? && @stack.last.first >= depth
          @stack << [depth, name]
          @stack.map(&:last).join("::")
        end
      end

      # @param root [String] repository root
      def initialize(root)
        @root = root
      end

      # Reads the moved Ruby files, so call it before they move.
      #
      # @param entries [Array<Entry>]
      # @return [Array<Hash>] `{ "from", "to", "constants" }` for each Ruby file
      def moves(entries)
        entries.select(&:ruby?).map { |entry| entry.record(constants_of(entry)) }
      end

      # @param moves [Array<Hash>] the result of {#moves}
      # @param renames [Hash{String => String}] explicit constant renames
      # @return [void]
      def record(moves:, renames:)
        document = existing
        document["moves"] += moves
        document["renames"] = document["renames"].merge(renames)
        FileUtils.mkdir_p(File.dirname(path))
        File.write(path, YAML.dump(document))
      end

      # @return [String]
      def path
        File.join(@root, PATH)
      end

      private

      def constants_of(entry)
        Declarations.new(File.read(File.join(@root, entry.from))).constants
      end

      def existing
        loaded = File.file?(path) ? YAML.safe_load_file(path) : nil
        { "moves" => [], "renames" => {} }.merge(loaded || {})
      end
    end
  end
end
