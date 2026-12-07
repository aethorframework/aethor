#!/usr/bin/env ruby
# frozen_string_literal: true

# Lists the code, locale keys and packaged files that nothing seems to use.
#
# Usage: bundle exec ruby dev/dead_code/report.rb [--reuse]
#   1. Runs the suite with coverage (DEAD_CODE_COVERAGE=rspec), then each safe command (run_verbs.rb).
#      --reuse skips both and reads tmp/dead_code/coverage from the last run.
#   2. Runs debride (its own bundle, dev/dead_code/Gemfile) over lib/ and bin/aethor.
#   3. Joins both with a constant scan, a locale key scan and an asset scan, drops what
#      dev/dead_code/keep.yml covers, and writes tmp/dead_code/report.md.
# Exit status 1 when a candidate or a stale keep entry is left, so it can run as a check.
require "fileutils"
require_relative "coverage_data"
require_relative "evidence"
require_relative "unused_files"
require_relative "methods"
require_relative "constants"
require_relative "locale_keys"
require_relative "assets"
require_relative "keep"
require_relative "markdown"
require_relative "run_verbs"

# Maintainer tools of the aethor checkout (`dev/`): not part of the gem.
module Dev
  # The dead code report and its parts.
  module DeadCode
    # Runs every scan and writes the report.
    class Report
      ROOT = File.expand_path("../..", __dir__)
      OUTPUT = File.join("tmp", "dead_code", "report.md")

      # @param root [String]
      def initialize(root: ROOT)
        @root = root
      end

      # Runs the suite and the safe commands with coverage, from a clean coverage directory.
      #
      # @return [void]
      # @raise [RuntimeError] when the suite fails
      def collect
        FileUtils.rm_rf(File.join(@root, "tmp", "dead_code", "coverage"))
        suite = system(
          { "DEAD_CODE_COVERAGE" => "rspec" },
          "bundle",
          "exec",
          "rspec",
          "--format",
          "progress",
          chdir: @root,
        )
        raise "the suite failed; the report needs a green suite" unless suite

        RunVerbs.new(root: @root).call
      end

      # @param keep [Keep]
      # @return [Array(Array<Candidate>, Array<Keep::Entry>)] open candidates and stale keep entries
      def analyse(keep = Keep.load)
        keep.partition(candidates)
      end

      # @param open [Array<Candidate>]
      # @param stale [Array<Keep::Entry>]
      # @return [String] the path of the report
      def write(open, stale)
        path = File.join(@root, OUTPUT)
        FileUtils.mkdir_p(File.dirname(path))
        File.write(path, Markdown.new(open, stale).to_s)
        path
      end

      private

      def candidates
        suite, commands = CoverageData.load(@root)
        evidence = Evidence.new(suite:, commands:)
        [
          *UnusedFiles.new(@root, evidence).candidates,
          *Methods.new(Methods.debride(@root), evidence).candidates,
          *Constants.new(@root).candidates,
          *LocaleKeys.new(@root).candidates,
          *Assets.new(@root).candidates,
        ]
      end
    end
  end
end

if $PROGRAM_NAME == __FILE__
  report = Dev::DeadCode::Report.new
  report.collect unless ARGV.include?("--reuse")
  open, stale = report.analyse
  puts "#{open.size} candidates, #{stale.size} stale keep entries: #{report.write(open, stale)}"
  exit(open.empty? && stale.empty? ? 0 : 1)
end
