# frozen_string_literal: true

require "aethor/cli"
require "aethor/cli/helpers/argv_normalizer"
require "aethor/pipeline/pack/errors"
require "aethor/workspace/binding/installation_errors"
require_relative "failure"
require_relative "../support/kit"

# Namespace for aethor CLI entry point and shared module hierarchy.
module Aethor
  # Loads locales and extensions, then starts the command line.
  module Boot
    # Shared CLI entry, loaded after locales and extensions are set up.
    module Entry
      class << self
        # @param argv [Array<String>] command-line arguments
        # @param config [Hash] Thor configuration options
        # @return [void]
        # @raise [Thor::Error] with the message of a {Pipeline::Pack::ValidationError} or an
        #   {Aethor::Workspace::Binding::InstallationError}, and with a short report ({Failure}) of any other
        #   error no verb handled, so the user never gets a backtrace without asking for it
        def start(argv = ARGV, config = {})
          dispatch(argv.empty? ? ["help"] : argv.dup, config)
        rescue Thor::Error
          raise
        rescue StandardError => error
          raise Thor::Error, report(error, argv)
        end

        private

        # A pack or installation error says what to fix already; any other gets the short report.
        def report(error, argv)
          case error
          when Pipeline::Pack::ValidationError, Aethor::Workspace::Binding::InstallationError then error.message
          else Failure.message(error, argv)
          end
        end

        def dispatch(argv, config)
          return $stdout.puts(Aethor::VERSION) if version_request?(argv)

          Aethor::CLI.start(Cli::Helpers::ArgvNormalizer.normalize(argv), config)
        end

        # +aethor -v+ and +aethor --version+ (the latter may come with the verbose flag). After a command,
        # +-v+ is +--verbose+.
        def version_request?(argv)
          argv == ["-v"] || argv.reject { |token| %w[-v --verbose].include?(token) } == ["--version"]
        end
      end
    end
  end

  class << self
    # @param argv [Array<String>] command-line arguments
    # @param config [Hash] Thor configuration options
    # @return [void]
    def start(argv = ARGV, config = {})
      Boot::Entry.start(argv, config)
    end
  end
end
