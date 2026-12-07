# frozen_string_literal: true

require "json"
require_relative "../../../../support/process_runner"

module Aethor
  module Workspace
    module Apps
      module Contract
        module Standardize
          # Asks `aethorify` what it would still change in an app, so aethor keeps no list of the
          # files `aethorify` writes: it runs `aethorify init --dry-run --json` in the checkout and
          # reads the document. `aethorify` is an external requirement, so every way the question
          # can fail is an answer that says it could not tell, never a gap.
          class AethorifyInit
            ARGV = %w[aethorify init --dry-run --json].freeze
            DOCUMENT_VERSION = 1
            TIMEOUT = 120
            UNKNOWN_OPTION = /unknown switch/i

            # A group of files that only work together, which `aethorify init` leaves as they are because the
            # app changed some of them: +adapter+ owns them, +paths+ are all of them, +changed+ the ones the app
            # changed.
            Hold = Data.define(:adapter, :paths, :changed)

            # +adapters+ are the labels `aethorify init` would still apply (`guides/agents`); +holds+ the {Hold}s
            # it leaves alone (none from an `aethorify` that does not report them); +unchecked+ is nil, or an
            # {Unchecked} when the run could not tell.
            Answer = Data.define(:adapters, :unchecked, :holds) do
              def initialize(adapters:, unchecked:, holds: [])
                super
              end
            end

            # Why the run could not tell. +reason+ is +:absent+ (no `aethorify`), +:unsupported+ (an
            # `aethorify` that cannot report in JSON, or a document of another version), +:failed+
            # or +:timeout+; +detail+ is the first line `aethorify` wrote to stderr, or nil.
            Unchecked = Data.define(:reason, :detail)

            class << self
              # @param path [String] the checkout of a Rails app
              # @return [Answer]
              def call(path)
                answer(::Aethor::Support::ProcessRunner.capture(*ARGV, chdir: path, timeout: TIMEOUT))
              rescue Errno::ENOENT
                unchecked(:absent)
              end

              private

              def answer(result)
                return failed(result.stderr.to_s) unless result.success

                read(result.stdout.to_s) || unchecked(:unsupported)
              end

              # @return [Answer, nil] nil when the output is not a document this class reads
              def read(output)
                document = parse(output)
                if document
                  Answer.new(adapters: labels(document["adapters"]), unchecked: nil, holds: holds(document["holds"]))
                end
              rescue KeyError, TypeError
                nil
              end

              # @return [Hash, nil] nil when the output is not a document this class reads
              def parse(output)
                document = JSON.parse(output)
                document if document.is_a?(Hash) && document["version"] == DOCUMENT_VERSION
              rescue JSON::ParserError
                nil
              end

              def labels(adapters)
                Array(adapters)
                  .select { |adapter| adapter["status"] == "missing" }
                  .map { |adapter| adapter.fetch("adapter") }
              end

              def holds(entries)
                Array(entries).map do |entry|
                  Hold.new(adapter: entry["adapter"], paths: entry["paths"], changed: entry["changed"])
                end
              end

              def failed(stderr)
                return unchecked(:unsupported) if stderr.match?(UNKNOWN_OPTION)
                return unchecked(:timeout) if stderr.end_with?(::Aethor::Support::TimedCapture::TIMED_OUT)

                unchecked(:failed, stderr.lines.map(&:strip).find { |line| !line.empty? })
              end

              def unchecked(reason, detail = nil)
                Answer.new(adapters: [], unchecked: Unchecked.new(reason:, detail:))
              end
            end
          end
        end
      end
    end
  end
end
