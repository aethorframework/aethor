# frozen_string_literal: true

require_relative "handoff"
require_relative "paths"

module Dev
  class Move
    # What a move cannot fix by itself and a person must check.
    class Warnings
      PATH_FROM_FILE = /__dir__|__FILE__/
      LEFTOVER_REQUIRE = /require_relative\s+["']\.["']/

      # @param root [String] repository root
      def initialize(root)
        @root = root
      end

      # @param entries [Array<Entry>] the moved files
      # @return [Array<String>]
      def for(entries)
        [*paths_from_file(entries), *namespace_mismatches(entries), *leftover_requires]
      end

      private

      # A file under lib/ must declare the constant its path spells, `pipeline/lock/writer.rb` ->
      # `Aethor::Pipeline::Lock::Writer`. A move changes the path, not the nesting inside the file.
      def namespace_mismatches(entries)
        moved = entries.select(&:ruby?).map(&:to).select { |path| path.start_with?("lib/") }
        moved
          .reject { |path| declares_path?(path) }
          .map { |path| "namespace does not match the path, edit by hand: #{path}" }
      end

      def declares_path?(relative)
        source = File.read(File.join(@root, relative))
        Handoff::Declarations.new(source).constants.include?(Paths.constant(relative))
      end

      # A path built from `__dir__` keeps its number of `..`, so it breaks when the depth changes.
      def paths_from_file(entries)
        moved = entries.select(&:ruby?).map(&:to)
        moved
          .select { |path| mentions?(path, PATH_FROM_FILE) }
          .map { |path| "path built from __dir__, check it still resolves: #{path}" }
      end

      def leftover_requires
        files = Dir.glob(File.join(@root, "lib", "**", "*.rb")).select do |file|
          File.read(file).match?(LEFTOVER_REQUIRE)
        end
        files.map { |file| "require_relative \".\" in #{file.delete_prefix("#{@root}/")}" }
      end

      def mentions?(relative, pattern)
        File.read(File.join(@root, relative)).match?(pattern)
      end
    end
  end
end
