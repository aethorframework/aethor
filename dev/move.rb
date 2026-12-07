#!/usr/bin/env ruby
# frozen_string_literal: true

# Moves a file or a directory of lib/aethor and keeps everything that points at it consistent.
#
# Usage: ruby dev/move.rb [--dry-run] [--const OLD=NEW]... FROM TO
#   FROM, TO   paths under lib/aethor, e.g. `helpers/docker_engine.rb adapters/runtime/docker/engine.rb`
#   --const    a constant to rename in lib, spec, dev, script and bin (repeatable)
#   --dry-run  print the files that would move and change nothing
#
# What it does, in order:
#   1. Refuses to run when something is staged, so the renames are the only staged change
#      (a dry run skips this check).
#   2. `git mv` the lib files, their mirrored specs (spec/aethor/...) and locale files (config/locales/...).
#   3. Rewrites `require_relative` and `require "aethor/..."` in every Ruby file that points at them.
#   4. Renames the constants given with --const and the dotted I18n scopes of the moved path.
#   5. Re-nests the keys of the moved locale files.
#   6. Appends the moves to tmp/constant-moves.yml (Dev::Move::Handoff::PATH).
#   7. Warns about what it cannot fix: `__dir__` paths in moved files, `require_relative "."`, and
#      locale files it could not re-nest.
require "optparse"
require_relative "move/git"
require_relative "move/entry"
require_relative "move/plan"
require_relative "move/requires"
require_relative "move/texts"
require_relative "move/locales"
require_relative "move/handoff"
require_relative "move/warnings"
require_relative "move/nesting"
require_relative "move/relative_references"

# Maintainer tools of the aethor checkout (`dev/`): not part of the gem.
module Dev
  # Moves files of lib/aethor and their mirrors.
  class Move
    # Raised when a move cannot start.
    class Error < StandardError
    end

    # What to move.
    #
    # +from+ and +to+ are paths under lib/aethor; +constants+ maps old constants to new ones.
    Request = Data.define(:from, :to, :root, :constants)

    # What the rewriting of the Ruby sources did.
    Sources = Data.define(:requires, :texts, :renames, :warnings) do
      # @param entries [Array<Entry>]
      # @param locales [Integer] locale files re-nested
      # @param warnings [Array<String>] warnings of the later passes
      # @return [Result]
      def result(entries, locales:, warnings:)
        Result.new(entries:, requires:, texts:, locales:, warnings: [*self.warnings, *warnings])
      end
    end

    # What a move did.
    Result = Data.define(:entries, :requires, :texts, :locales, :warnings) do
      class << self
        # A plan that changed nothing.
        def planned(entries)
          new(entries:, requires: 0, texts: 0, locales: 0, warnings: [])
        end
      end
    end

    class << self
      # @param request [Request]
      # @return [Result] the files that would move, with nothing changed
      # @raise [Error] when the move cannot start
      def plan(request)
        Result.planned(new(request).entries)
      end

      # @param request [Request]
      # @return [Result]
      # @raise [Error] when the move cannot start
      def call(request)
        new(request).call
      end
    end

    # @param request [Request]
    def initialize(request)
      @request = request
    end

    # @return [Array<Entry>] every file that would move
    # @raise [Error] when the source is missing or the destination exists
    def entries
      plan.entries
    end

    # @return [Result]
    # @raise [Error] when something is staged, the source is missing or the destination exists
    def call
      ensure_clean_index
      files = entries
      moves = handoff.moves(files)
      apply(files)
      finish(files, moves)
    end

    private

    def ensure_clean_index
      raise Error, "something is staged; commit or unstage it first" unless git.clean_index?
    end

    def finish(files, moves)
      sources = rewrite_sources(files)
      handoff.record(moves:, renames: sources.renames)
      report(files, sources)
    end

    def apply(files)
      files.each { |entry| git.move(**entry.to_h) }
      git.prune(files.map(&:directory).uniq)
    end

    def git
      Git.new(@request.root)
    end

    def plan
      Plan.new(root: @request.root, from: @request.from, to: @request.to)
    end

    def handoff
      Handoff.new(@request.root)
    end

    # Requires, nesting and constants of the moved files, and the renames they imply.
    def rewrite_sources(files)
      root = @request.root
      nesting = Nesting.apply(root, files)
      renames = nesting.renames.merge(@request.constants)
      Sources.new(
        requires: Requires.new(root:, entries: files).rewrite,
        texts: Texts.new(root:, constants: renames, scopes: plan.scopes).rewrite,
        renames:,
        warnings: nesting.warnings,
      )
    end

    def report(files, sources)
      root = @request.root
      locales, skipped = plan.locales.renest_files(files.select(&:locale?))
      relative = RelativeReferences.new(root, sources.renames).warnings
      sources.result(files, locales:, warnings: [*Warnings.new(root).for(files), *skipped, *relative])
    end
  end
end

if $PROGRAM_NAME == __FILE__
  options = { dry_run: false, constants: {} }
  parser = OptionParser.new do |opts|
    opts.banner = "Usage: ruby dev/move.rb [--dry-run] [--const OLD=NEW]... FROM TO"
    opts.on("--dry-run", "Print the files that would move") { options[:dry_run] = true }
    opts.on("--const OLD=NEW", "Rename a constant") do |pair|
      old, new = pair.split("=", 2)
      options[:constants][old] = new
    end
  end
  from, to = parser.parse!(ARGV)
  abort(parser.help) unless from && to

  request = Dev::Move::Request.new(from:, to:, root: File.expand_path("..", __dir__), constants: options[:constants])
  begin
    result = options[:dry_run] ? Dev::Move.plan(request) : Dev::Move.call(request)
  rescue Dev::Move::Error => error
    abort("error  #{error.message}")
  end
  puts(result.entries.map { |entry| "#{entry.from} -> #{entry.to}" })
  puts("requires rewritten in #{result.requires} files, texts in #{result.texts}, locales #{result.locales}")
  warn(result.warnings.map { |warning| "warning  #{warning}" })
end
