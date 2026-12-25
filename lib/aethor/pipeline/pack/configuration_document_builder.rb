# frozen_string_literal: true

require_relative "platform_document"
require_relative "binding"
require_relative "errors"
require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      # Builds an immutable {ConfigurationDocument} from a validated raw configuration mapping.
      module ConfigurationDocumentBuilder
        module_function

        # @param raw [Hash]
        # @return [ConfigurationDocument]
        def build(raw)
          ConfigurationDocument.new(identity: build_identity(raw), facets: build_facets(raw))
        end

        def build_facets(raw)
          ConfigurationDocument::Facets.new(
            runtime: Pack::PlatformDocument::Runtime.new(
              implementation: raw.fetch(:runtime).fetch(:implementation).to_s
            ),
            network: build_network(raw[:network]),
            policy: build_policy(raw[:policy]),
            profiles: build_profiles(raw.fetch(:profiles)),
          )
        end

        def build_identity(raw)
          ConfigurationDocument::Identity.new(
            api_version: raw.fetch(:apiVersion),
            metadata: ConfigurationDocument::Metadata.new(name: raw.fetch(:metadata).fetch(:name).to_s),
          )
        end

        def mapping(raw)
          raw if raw.is_a?(Hash)
        end

        def build_network(raw)
          mapping(raw)&.then do |network|
            Pack::PlatformDocument::Network.new(
              domain: network.fetch(:domain).to_s,
              ingress: network.fetch(:ingress).to_s,
              dns: network.fetch(:dns).to_s,
              **{ static_hosting: optional_string(network[:static_hosting]) }.compact,
            )
          end
        end

        def build_policy(raw)
          mapping(raw)&.then do |policy|
            ConfigurationDocument::Policy.new(
              lifecycle: policy.fetch(:lifecycle).to_s,
              destroy: policy.fetch(:destroy).to_s,
              domain_pattern: optional_string(policy[:domain_pattern]),
            )
          end
        end

        def optional_string(value)
          return unless value.is_a?(String) || value.is_a?(Symbol)

          value.to_s
        end

        def build_profiles(raw)
          raw.to_h { |name, body| [name.to_s, build_profile_body(body)] }
        end

        def build_profile_body(raw)
          body = mapping(raw) || raise(ValidationError, ["profile body must be a mapping"])
          body.to_h { |key, value| build_profile_entry(key.to_sym, value) }
        end

        def build_profile_entry(capability_id, value)
          return [capability_id, Binding.build(capability_id, value)] unless capability_id == :observability

          [:observability, build_observability(value)]
        end

        def build_observability(raw)
          facets = mapping(raw) || raise(ValidationError, ["observability must be a mapping"])
          facets.to_h do |facet, body|
            facet_id = facet.to_sym
            [facet_id, Binding.build(:observability, body, facet: facet_id)]
          end
        end
      end
    end
  end
end
