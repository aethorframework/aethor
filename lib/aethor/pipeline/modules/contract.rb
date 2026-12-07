# frozen_string_literal: true

require "dry/validation"

require_relative "schema"

module Aethor
  module Pipeline
    module Modules
      # Structural contract for module manifests (dry-schema via dry-validation).
      class Contract < Dry::Validation::Contract
        schema do
          required(:apiVersion).filled(:string, eql?: Schema::API_VERSION)
          required(:kind).filled(:string, eql?: Schema::KIND)

          required(:metadata).hash do
            required(:name).filled(:string)
            optional(:version).maybe(:string)
            required(:description).filled(:string)
          end

          required(:capabilities).hash do
            required(:provides).array(:string)
          end

          optional(:dependencies).hash do
            optional(:modules).array(:string)
            optional(:capabilities).array(:string)
          end

          optional(:assets).hash do
            optional(:compose).maybe(:string)
          end

          optional(:health).hash do
            optional(:type).maybe(:string)
            optional(:test).maybe(:string)
          end
        end
      end
    end
  end
end
