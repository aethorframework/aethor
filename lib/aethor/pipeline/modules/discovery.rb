# frozen_string_literal: true

require "pathname"

require_relative "parser"
require_relative "schema"

module Aethor
  module Pipeline
    module Modules
      # Discovers module manifests on disk.
      class Discovery
        class << self
          # @param root [String]
          # @return [Array<String>] module names with valid manifest paths
          def discover(root: Schema::MODULES_ROOT)
            new(root).discover
          end
        end

        # @param root [String]
        def initialize(root = Schema::MODULES_ROOT)
          @root = Pathname.new(root)
        end

        # @return [Array<String>]
        def discover
          return [] unless root.directory?

          Dir.children(root.to_s).sort.filter_map do |entry|
            manifest = root.join(entry, Schema::MANIFEST_FILENAME)
            entry if manifest.file?
          end
        end

        private

        attr_reader :root
      end
    end
  end
end
