# frozen_string_literal: true

require "yaml"

require_relative "schema"

module Aethor
  module Pipeline
    module Rendering
      # Deterministic merge engine for modular compose documents.
      class ComposeMerger
        SECTIONS = %i[services volumes networks secrets].freeze

        class << self
          # @param documents [Array<Hash>]
          # @param namespace [String] workspace metadata.name
          # @return [Hash]
          def merge(documents, namespace:)
            new(documents, namespace:).merge
          end
        end

        # @param documents [Array<Hash>]
        # @param namespace [String]
        def initialize(documents, namespace:)
          @documents = documents
          @namespace = namespace
        end

        # @return [Hash]
        def merge
          merged = { services: {}, volumes: {}, networks: {}, secrets: {} }
          documents.each { |document| DocumentSectionMerger.merge!(merged, document) }
          apply_ensurers(merged)
          merged
        end

        private

        attr_reader :documents, :namespace

        # @param merged [Hash]
        # @return [void]
        def apply_ensurers(merged)
          DefaultNetworkEnsurer.ensure!(merged, namespace:)
          ProjectNameEnsurer.ensure!(merged, namespace:)
        end
      end

      # Merges compose document sections into an accumulator hash.
      module DocumentSectionMerger
        SECTIONS = ComposeMerger::SECTIONS

        module_function

        # @param merged [Hash]
        # @param document [Hash]
        # @return [void]
        def merge!(merged, document)
          SECTIONS.each do |section|
            entries = document[section] || document[section.to_s]
            next unless entries.is_a?(Hash)

            merged[section].merge!(entries.transform_keys(&:to_sym))
          end
        end
      end

      # Ensures the platform network entry exists after merging.
      module DefaultNetworkEnsurer
        module_function

        # @param merged [Hash]
        # @param namespace [String]
        # @return [void]
        def ensure!(merged, namespace:)
          networks = merged[:networks]
          key = Schema::NETWORK_KEY.to_sym
          entry = networks[key] || {}
          networks[key] = entry.merge(name: namespace)
        end
      end

      # Pins the Compose project name so Aethor-managed resources are namespaced.
      module ProjectNameEnsurer
        module_function

        # @param merged [Hash]
        # @param namespace [String]
        # @return [void]
        def ensure!(merged, namespace:)
          merged[:name] = namespace
        end
      end
    end
  end
end
