# frozen_string_literal: true

require "dry/validation"
require "json"

require_relative "../../../extensions"
require_relative "capabilities_schema"
require_relative "schema"
require_relative "service_schema"

module Aethor
  module Pipeline
    module Pack
      module Workspace
        # Structural contract for workspace YAML (dry-schema via dry-validation).
        class Contract < Dry::Validation::Contract
          EMPTY_CONTEXT = {}.freeze

          config.validate_keys = true

          schema do
            required(:apiVersion).filled(:string, eql?: Schema::API_VERSION)
            required(:kind).filled(:string, eql?: Schema::KIND)

            required(:metadata).hash do
              required(:name).filled(:string)
              optional(:displayName).maybe(:string)
              optional(:description).maybe(:string)
            end

            required(:services).filled

            optional(:network).hash do
              required(:domain).filled(:string)
            end

            optional(:policy).hash do
              required(:lifecycle).filled(:string)
              required(:destroy).filled(:string)
              optional(:domain_pattern).maybe(:string)
            end
          end

          rule(:services) do
            ServiceSchema.errors(_context[:services]).each { |message| base.failure(message) }
          end

          # The sections extensions own: each is checked by its own contract, and hidden from the key validator.
          rule do
            _context.fetch(:sections, {}).each do |section, value|
              section.errors(value).each { |message| base.failure(message) }
            end
            _context.fetch(:unknown, []).each { |key| base.failure(Contract.unknown_section(key)) }
          end

          # The capabilities and their contract ({CapabilitiesSchema}), hidden from the key validator.
          rule do
            next unless _context.key?(:capabilities)

            capabilities = JSON.parse(JSON.generate(_context[:capabilities]))
            CapabilitiesSchema.errors(capabilities).each { |message| base.failure(message) }
          end

          class << self
            # @param key [Symbol, String] a top-level key neither aethor nor an installed extension owns
            # @return [String]
            def unknown_section(key)
              "#{key} is not a section of workspace.yml; install the extension that owns it, or remove it"
            end
          end

          # Hides the dynamic service map from the envelope's key validator and hands it to
          # the `services` rule through the rule context instead.
          # @param input [Hash]
          # @param context [Hash]
          # @return [Dry::Validation::Result]
          def call(input, context = EMPTY_CONTEXT)
            masked, rule_context = ServiceSchema.mask(input, context)
            masked, rule_context = Contract.mask_capabilities(masked, rule_context)
            owned, sections = Contract.owned_sections(masked)
            known, unknown = Contract.known_keys(owned)

            super(known, rule_context.merge(sections:, unknown:))
          end

          class << self
            # The capabilities are checked by {CapabilitiesSchema}, not by the schema's keys.
            #
            # @param input [Object]
            # @param context [Hash]
            # @return [Array(Object, Hash)]
            def mask_capabilities(input, context)
              return [input, context] unless input.is_a?(Hash) && input.key?(:capabilities)

              [input.except(:capabilities), context.merge(capabilities: input[:capabilities])]
            end

            # @param input [Object]
            # @return [Array(Object, Array<Symbol, String>)] the input without the top-level keys nobody owns, and
            #   those keys
            def known_keys(input)
              return [input, []] unless input.is_a?(Hash)

              unknown = input.keys.reject { |key| Extensions::WorkspaceSection::RESERVED.include?(key.to_s) }
              [input.except(*unknown), unknown]
            end

            # @param input [Object]
            # @return [Array(Object, Hash{Extensions::WorkspaceSection => Object})] the input without the sections
            #   extensions own, and those sections with what the file says under each
            def owned_sections(input)
              return [input, {}] unless input.is_a?(Hash)

              owned = Extensions.workspace_sections.filter_map do |section|
                key = section.name
                [section, input[key]] if input.key?(key)
              end.to_h
              [input.except(*owned.keys.map(&:name)), owned]
            end
          end
        end
      end
    end
  end
end
