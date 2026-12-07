# frozen_string_literal: true

require_relative "binding"
require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      # Semantic checks for pack configuration documents beyond dry-validation.
      module ConfigurationSemantics
        module_function

        # Runtime, policy, and profile catalog.
        #
        # @param raw [Hash]
        # @return [Array<String>]
        def validate(raw)
          errors = []
          errors.concat(validate_runtime(raw))
          errors.concat(validate_policy(raw))
          errors.concat(validate_profiles(raw))
          errors
        end

        def validate_policy(raw)
          return [] unless raw.key?(:policy)

          policy = raw[:policy]
          return ["policy must be a mapping"] unless policy.is_a?(Hash)

          validate_policy_fields(policy)
        end

        def validate_policy_fields(policy)
          one_of_errors("policy.lifecycle", policy[:lifecycle], Schema::LIFECYCLES) +
            one_of_errors("policy.destroy", policy[:destroy], Schema::DESTROY_EXPECTATIONS) +
            validate_domain_pattern(policy[:domain_pattern])
        end

        def one_of_errors(label, value, allowed)
          return [] if allowed.include?(value.to_s)

          ["#{label} must be one of: #{allowed.join(', ')}"]
        end

        def validate_domain_pattern(pattern)
          return [] unless pattern.is_a?(String) || pattern.is_a?(Symbol)
          return [] unless pattern.to_s.strip.empty?

          ["policy.domain_pattern must be a non-empty string when set"]
        end

        def validate_runtime(raw)
          implementation = raw.dig(:runtime, :implementation).to_s
          return [] if Schema::RUNTIMES.map(&:to_s).include?(implementation)

          ["runtime.implementation must be one of: #{Schema::RUNTIMES.join(', ')}"]
        end

        def validate_profiles(raw)
          profiles = raw[:profiles]
          return ["profiles must be a mapping"] unless profiles.is_a?(Hash)
          return ["profiles must not be empty"] if profiles.empty?

          forbidden_default_profile_key_errors(raw) +
            required_default_profile_errors(profiles) +
            profiles.flat_map { |name, body| validate_profile_body(name, body) }
        end

        def forbidden_default_profile_key_errors(raw)
          return [] unless raw.key?(:default_profile) || raw.key?(Schema::FORBIDDEN_DEFAULT_PROFILE_KEY)

          ["#{Schema::FORBIDDEN_DEFAULT_PROFILE_KEY} is not allowed; use profiles.#{Schema::DEFAULT_PROFILE_NAME}"]
        end

        def required_default_profile_errors(profiles)
          name = Schema::DEFAULT_PROFILE_NAME
          return [] if profiles.key?(name.to_sym) || profiles.key?(name)

          ["profiles must include #{name.inspect}"]
        end

        def validate_profile_body(name, body)
          return ["profile #{name} must be a mapping"] unless body.is_a?(Hash)

          body.flat_map do |capability_id, leaf|
            validate_capability_leaf(name, capability_id, leaf)
          end
        end

        def validate_capability_leaf(profile_name, capability_id, leaf)
          id = capability_id.to_sym
          if id == :observability
            return validate_observability(profile_name, leaf)
          end

          unless Schema::SIMPLE_CAPABILITIES.include?(id)
            return ["profile #{profile_name} has unknown capability #{id}"]
          end

          Binding.validate_raw(leaf).map { |message| "profile #{profile_name}.#{id}: #{message}" }
        end

        def validate_observability(profile_name, leaf)
          return ["profile #{profile_name}.observability must be a mapping"] unless leaf.is_a?(Hash)

          leaf.flat_map { |facet, body| validate_facet(profile_name, facet.to_sym, body) }
        end

        def validate_facet(profile_name, facet_id, body)
          unless Schema::OBSERVABILITY_FACETS.include?(facet_id)
            return ["profile #{profile_name}.observability has unknown facet #{facet_id}"]
          end

          Binding.validate_raw(body).map do |message|
            "profile #{profile_name}.observability.#{facet_id}: #{message}"
          end
        end
      end
    end
  end
end
