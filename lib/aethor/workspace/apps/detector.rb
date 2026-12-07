# frozen_string_literal: true

module Aethor
  module Workspace
    module Apps
      # Detects a repository's project type from conventional filesystem markers.
      class Detector
        UNKNOWN = :unknown
        RAILS = :rails

        class << self
          # @param path [String] absolute path to a local repository
          # @return [Symbol] project type (e.g. +:rails+, +:unknown+)
          def detect(path)
            new(path).detect
          end
        end

        # @param path [String]
        def initialize(path)
          @path = path
        end

        # @return [Symbol]
        def detect
          return RAILS if rails?

          UNKNOWN
        end

        private

        attr_reader :path

        def rails?
          file?("Gemfile") && file?(File.join("config", "application.rb"))
        end

        def file?(relative)
          File.file?(File.join(path, relative))
        end
      end
    end
  end
end
