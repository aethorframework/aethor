# frozen_string_literal: true

require_relative "entry"
require_relative "locales"

module Dev
  class Move
    # Which files a move touches: the lib files, their mirrored specs and their locale files.
    class Plan
      LIB = "lib/aethor"
      SPEC = "spec/aethor"
      LOCALES = "config/locales"

      # @param root [String] repository root
      # @param from [String] file or directory under lib/aethor
      # @param to [String] destination under lib/aethor
      def initialize(root:, from:, to:)
        @root = root
        @from = from
        @to = to
      end

      # @return [Array<Entry>] every file to move, lib files first
      # @raise [Error] when the source is missing or the destination exists
      def entries
        raise Error, "#{LIB}/#{@from} does not exist" unless exist?("#{LIB}/#{@from}")
        raise Error, "#{LIB}/#{@to} already exists" if exist?("#{LIB}/#{@to}")

        [*lib_entries, *spec_entries, *locale_entries]
      end

      # @return [String] the moved path without its `.rb` extension, e.g. "pipeline/pack"
      def from_stem
        @from.delete_suffix(".rb")
      end

      # @return [String]
      def to_stem
        @to.delete_suffix(".rb")
      end

      # @return [Hash{String => String}] the dotted I18n scope of the moved path, old => new
      def scopes
        from = from_stem.tr("/", ".")
        to = to_stem.tr("/", ".")
        from.include?(".") && from != to ? { from => to } : {}
      end

      # @return [Locales] the re-nesting of the moved locale files
      def locales
        Locales.new(root: @root, from: from_stem.split("/"), to: to_stem.split("/"))
      end

      private

      def lib_entries
        tree_entries("#{LIB}/#{@from}", "#{LIB}/#{@to}")
      end

      def spec_entries
        [
          *tree_entries("#{SPEC}/#{from_stem}_spec.rb", "#{SPEC}/#{to_stem}_spec.rb"),
          *tree_entries("#{SPEC}/#{from_stem}", "#{SPEC}/#{to_stem}"),
        ]
      end

      def locale_entries
        tree_entries("#{LOCALES}/#{from_stem}", "#{LOCALES}/#{to_stem}")
      end

      def tree_entries(from, to)
        entry = Entry.new(from:, to:)
        return [] unless exist?(from)
        return [entry] unless File.directory?(absolute(from))

        files_under(from).map { |relative| entry.join(relative) }
      end

      def files_under(path)
        base = absolute(path)
        Dir[File.join(base, "**", "*")]
          .select { |file| File.file?(file) }
          .sort
          .map { |file| file.delete_prefix("#{base}/") }
      end

      def exist?(path)
        File.exist?(absolute(path))
      end

      def absolute(path)
        File.join(@root, path)
      end
    end
  end
end
