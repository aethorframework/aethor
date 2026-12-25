# frozen_string_literal: true

require "dry/validation"

require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      # Structural contract for the Local Configuration YAML (`local.yml`).
      #
      # Keeps runtime, network (domain/ingress/dns), policy, the required profile catalog, the services this
      # machine leaves out (`services.skip`) and the host it needs (`host.tools` per OS and `host.runtime_manager`).
      class LocalConfigurationContract < Dry::Validation::Contract
        config.validate_keys = false

        schema do
          required(:apiVersion).filled(:string, eql?: Schema::API_VERSION)
          required(:kind).filled(:string, eql?: Schema::CONFIGURATION_KIND)
          required(:metadata).hash do
            required(:name).filled(:string)
          end
          required(:runtime).hash do
            required(:implementation).filled(:string)
          end
          optional(:network).hash do
            required(:domain).filled(:string)
            required(:ingress).filled(:string)
            required(:dns).filled(:string)
            optional(:static_hosting).filled(:string)
          end
          optional(:policy).hash do
            required(:lifecycle).filled(:string)
            required(:destroy).filled(:string)
            optional(:domain_pattern).maybe(:string)
          end
          required(:profiles).hash
          optional(:services).hash do
            optional(:skip).array(:string)
          end
          optional(:host).hash do
            optional(:tools).hash
            optional(:runtime_manager).filled(:string)
          end
        end
      end
    end
  end
end
