# frozen_string_literal: true

require "dry/validation"

require_relative "schema"

module Aethor
  module Pipeline
    module Lock
      # Structural contract for aethor.lock (dry-schema via dry-validation).
      class Contract < Dry::Validation::Contract
        SCOPE = "pipeline.lock.contract"

        schema do
          required(:apiVersion).filled(:string, eql?: Schema::API_VERSION)
          required(:kind).filled(:string, eql?: Schema::KIND)

          required(:metadata).hash do
            required(:workspace).filled(:string)
            required(:platform).filled(:string)
            required(:profile).filled(:string)
          end

          required(:host).hash do
            required(:package_manager).filled(:string)
            required(:runtime_manager).filled(:string)
            required(:tools).hash
          end

          required(:runtime).hash do
            required(:implementation).filled(:string)
            optional(:version).maybe(:string)
          end

          required(:modules).hash
          required(:compatibility).hash do
            required(:lock_schema).filled(:string, eql?: Schema::API_VERSION)
            required(:module_count).filled(:integer)
          end
        end

        rule(:host) do
          next if value.nil?

          tools = value[:tools]
          next unless tools.is_a?(Hash)

          tools.each do |tool_name, entry|
            key([:host, :tools, tool_name]).failure(I18n.t("#{SCOPE}.must_be_mapping")) unless entry.is_a?(Hash)
          end
        end

        rule(:modules) do
          next if value.nil?

          value.each do |module_name, entry|
            next key([:modules, module_name]).failure(I18n.t("#{SCOPE}.must_be_mapping")) unless entry.is_a?(Hash)

            key([:modules, module_name, :version]).failure(I18n.t("#{SCOPE}.is_missing")) if entry[:version].nil?
          end
        end
      end
    end
  end
end
