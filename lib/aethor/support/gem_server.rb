# frozen_string_literal: true

require "rubygems"
require "rubygems/spec_fetcher"
require "socket"
require "timeout"

module Aethor
  module Support
    # Looks up the latest stable release of a gem on the configured gem server.
    #
    # Prereleases are ignored. Any failure to reach the server raises {Unavailable}.
    class GemServer
      # Raised when the gem server cannot be reached.
      class Unavailable < StandardError; end

      NETWORK_ERRORS = [Gem::RemoteFetcher::FetchError, SocketError, SystemCallError, Timeout::Error].freeze

      # @param fetcher [#spec_for_dependency, nil] defaults to +Gem::SpecFetcher.fetcher+
      def initialize(fetcher: nil)
        @fetcher = fetcher
      end

      # @param name [String]
      # @return [Gem::Version, nil] +nil+ when the server knows no stable release
      # @raise [Unavailable]
      def latest(name)
        versions(name).reject(&:prerelease?).max
      rescue *NETWORK_ERRORS => error
        raise Unavailable, error.message
      end

      private

      def versions(name)
        found, errors = fetcher.spec_for_dependency(Gem::Dependency.new(name, ">= 0"))
        raise Unavailable, errors.first.to_s if found.empty? && errors.any?

        found.map { |spec, _source| spec.version }
      end

      def fetcher
        @fetcher ||= Gem::SpecFetcher.fetcher
      end
    end
  end
end
