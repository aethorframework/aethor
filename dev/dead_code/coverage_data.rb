# frozen_string_literal: true

require "json"

module Dev
  module DeadCode
    # Line coverage by file under lib/, merged over a set of runs.
    #
    # The report keeps two sets apart: the suite (`rspec`) and the command runs (`verb:...`). Code that
    # only the suite ran may be reached only by its own spec, which by the plan does not make it live.
    class CoverageData
      RESULTSET = File.join("tmp", "dead_code", "coverage", ".resultset.json")
      SUITE = "rspec"

      # The coverage of one file.
      class FileCoverage
        # @param lines [Array<Integer, nil>] hits per line, nil for lines that are not code
        def initialize(lines)
          @lines = lines
        end

        # @return [Boolean] whether no line of code ran
        def unused?
          @lines.none? { |hits| hits.to_i.positive? }
        end

        # @param range [Range<Integer>] 1-based line numbers, as debride reports them
        # @return [Boolean] whether no line of code inside ran
        def unused_between?(range)
          range.none? { |number| @lines[number - 1].to_i.positive? }
        end

        # @param other [Array<Integer, nil>] the same file in another run
        # @return [FileCoverage] the sum of both
        def merge(other)
          FileCoverage.new(@lines.zip(other).map { |mine, theirs| mine && (mine + theirs.to_i) })
        end
      end

      class << self
        # @param root [String] the checkout
        # @return [Array(CoverageData, CoverageData)] the suite, then the command runs
        # @raise [Errno::ENOENT] when no run wrote coverage yet
        def load(root)
          runs = JSON.parse(File.read(File.join(root, RESULTSET)))
          suite, commands = runs.partition { |name, _run| name == SUITE }
          [new(root, suite.to_h.values), new(root, commands.to_h.values)]
        end
      end

      # @param root [String]
      # @param runs [Array<Hash>] SimpleCov run entries, each with a "coverage" section
      def initialize(root, runs)
        @root = root
        @files = {}
        runs.each { |run| add_run(run.fetch("coverage")) }
      end

      # @param relative [String] e.g. "lib/aethor/cli.rb"
      # @return [FileCoverage, nil] nil when the file was never loaded
      def [](relative)
        @files[relative]
      end

      # @param relative [String]
      # @param range [Range<Integer>, nil] lines of a method; nil for the whole file
      # @return [Boolean] whether a run executed that code
      def ran?(relative, range = nil)
        lines = self[relative]
        return false unless lines

        range ? !lines.unused_between?(range) : !lines.unused?
      end

      private

      def add_run(coverage)
        coverage.each { |path, data| add_file(path.delete_prefix("#{@root}/"), data.fetch("lines")) }
      end

      def add_file(relative, lines)
        known = @files[relative]
        @files[relative] = known ? known.merge(lines) : FileCoverage.new(lines)
      end
    end
  end
end
