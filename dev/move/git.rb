# frozen_string_literal: true

require "fileutils"
require "open3"

module Dev
  class Move
    # The few git operations a move needs, run in one repository.
    class Git
      # @param root [String] repository root
      def initialize(root)
        @root = root
      end

      # Staged pure renames are allowed: they are what earlier moves leave, and the edits a move makes
      # stay unstaged. Anything else staged (a new file, a changed one) stops the move.
      #
      # @return [Boolean] whether nothing but pure renames is staged
      def clean_index?
        output, _status = Open3.capture2("git", "diff", "--cached", "--name-status", "-M100%", chdir: @root)
        output.lines.all? { |line| line.start_with?("R100") }
      end

      # Moves a file with `git mv` so history follows it, or with a plain move when git does not track it.
      #
      # @param from [String] path relative to the root
      # @param to [String] path relative to the root
      # @return [void]
      def move(from:, to:)
        target = absolute(to)
        FileUtils.mkdir_p(File.dirname(target))
        FileUtils.mv(absolute(from), target) unless tracked_move(from, to)
      end

      # Removes the directories a move left empty, and their parents while they are empty too.
      #
      # @param directories [Array<String>] paths relative to the root
      # @return [void]
      def prune(directories)
        directories
          .flat_map { |directory| self.class.ancestors(directory) }
          .uniq
          .sort_by { |directory| -directory.length }
          .each { |directory| remove_if_empty(directory) }
      end

      class << self
        # @param directory [String] e.g. "lib/aethor/interactors/repos"
        # @return [Array<String>] it and every parent, e.g. "lib", "lib/aethor", ...
        def ancestors(directory)
          parts = directory.split("/")
          (1..parts.size).map { |size| parts.first(size).join("/") }
        end
      end

      private

      def remove_if_empty(relative)
        path = absolute(relative)
        Dir.rmdir(path) if File.directory?(path) && Dir.empty?(path)
      end

      def tracked_move(from, to)
        _output, status = Open3.capture2e("git", "mv", from, to, chdir: @root)
        status.success?
      end

      def absolute(path)
        File.join(@root, path)
      end
    end
  end
end
