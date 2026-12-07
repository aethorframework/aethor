# frozen_string_literal: true

require "yaml"

module Dev
  module DeadCode
    # Reviewed exceptions: code the report flags but that is live, with the reason.
    #
    # `dev/dead_code/keep.yml` lists entries `{ kind, pattern, reason }`. A pattern is a glob over the
    # candidate key (`Aethor::Cli::Commands::*#*`, `lib/aethor/{version,support/ruby_version}.rb`).
    class Keep
      PATH = File.join(__dir__, "keep.yml")

      # One reviewed exception.
      Entry = Data.define(:kind, :pattern, :reason) do
        # @param candidate [Candidate]
        # @return [Boolean]
        def covers?(candidate)
          candidate.kind.to_s == kind && File.fnmatch?(pattern, candidate.key, File::FNM_EXTGLOB)
        end

        # @param candidates [Array<Candidate>]
        # @return [Boolean] whether the entry covers one of them
        def covers_any?(candidates)
          candidates.any? { |candidate| covers?(candidate) }
        end

        # @return [String] one line of the report
        def to_s
          "- `#{kind}` `#{pattern}`"
        end
      end

      class << self
        # @param path [String]
        # @return [Keep]
        def load(path = PATH)
          entries = File.file?(path) ? YAML.safe_load_file(path).fetch("keep", []) : []
          new(entries.map { |entry| Entry.new(**entry.transform_keys(&:to_sym)) })
        end
      end

      # @param entries [Array<Entry>]
      def initialize(entries)
        @entries = entries
      end

      # @param candidates [Array<Candidate>]
      # @return [Array(Array<Candidate>, Array<Entry>)] the candidates no entry covers, and the entries
      #   that covered nothing (stale, to remove from keep.yml)
      def partition(candidates)
        open = candidates.reject { |candidate| kept?(candidate) }
        [open, @entries.reject { |entry| entry.covers_any?(candidates) }]
      end

      private

      def kept?(candidate)
        @entries.any? { |entry| entry.covers?(candidate) }
      end
    end
  end
end
