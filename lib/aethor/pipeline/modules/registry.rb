# frozen_string_literal: true

require_relative "discovery"
require_relative "parser"
require_relative "schema"

module Aethor
  module Pipeline
    module Modules
      # In-memory registry of discovered module manifests.
      class Registry
        class << self
          # @param root [String]
          # @return [Registry]
          def load(root: Schema::MODULES_ROOT)
            new(root).load
          end
        end

        # @param root [String]
        def initialize(root = Schema::MODULES_ROOT)
          @root = root
          @modules = {}
        end

        # @return [Registry]
        # @raise [ValidationError]
        def load
          Discovery.discover(root:).each do |name|
            register(Parser.load(name, root:))
          end

          self
        end

        # @param document [Document]
        # @return [void]
        def register(document)
          @modules[document.metadata.name] = document
        end

        # @param name [String]
        # @return [Document, nil]
        def find(name)
          modules[name.to_s]
        end

        # @return [Array<Document>]
        def all
          modules.values.sort_by { |document| document.metadata.name }
        end

        # @param name [String]
        # @return [Boolean]
        def registered?(name)
          modules.key?(name.to_s)
        end

        private

        attr_reader :root, :modules
      end
    end
  end
end
