# frozen_string_literal: true

require_relative "errors"

module Aethor
  module Extensions
    # Finds gems that declare +spec.metadata["aethor_extension"]+.
    class Discovery
      METADATA_KEY = "aethor_extension"

      # A gem name and the path to require.
      Candidate = Data.define(:name, :require_path) do
        # @return [void]
        # @raise [Error] when the require fails
        def require_extension
          require require_path
        rescue LoadError, StandardError => error
          raise Error, "extension #{name} could not be loaded: #{error.message}"
        end
      end

      class << self
        # @param spec [#metadata]
        # @return [String, nil] the declared require path
        def declared_path(spec)
          path = spec.metadata[METADATA_KEY].to_s.strip
          path unless path.empty?
        end
      end

      # @param specifications [#select] yields +Gem::Specification+-like objects
      def initialize(specifications = Gem::Specification)
        @specifications = specifications
      end

      # @return [Array<Candidate>] one per gem (newest version), sorted by gem name
      def call
        declaring.group_by(&:name).map { |name, specs| candidate(name, specs) }.sort_by(&:name)
      end

      private

      def declaring
        @specifications.select { |spec| self.class.declared_path(spec) }
      end

      def candidate(name, specs)
        Candidate.new(name:, require_path: self.class.declared_path(specs.max_by(&:version)))
      end
    end
  end
end
