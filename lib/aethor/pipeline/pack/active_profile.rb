# frozen_string_literal: true

require_relative "errors"
require_relative "loader"
require_relative "profile_selection"
require_relative "schema"
require_relative "variant_check"

module Aethor
  module Pipeline
    module Pack
      # Reads/writes the active local profile name under `.aethor/state/profile`.
      module ActiveProfile
        class << self
          # @param product_root [String]
          # @return [String, nil]
          def local_name(product_root)
            ProfileSelection.read(product_root)
          end

          # @param product_root [String]
          # @param configuration [ConfigurationDocument]
          # @return [String]
          # @raise [ValidationError]
          def name(product_root, configuration:)
            local = local_name(product_root)
            return local if local
            return Schema::DEFAULT_PROFILE_NAME if configuration.profile?(Schema::DEFAULT_PROFILE_NAME)

            raise ValidationError, ["profiles must include #{Schema::DEFAULT_PROFILE_NAME.inspect}"]
          end

          # @param product_root [String]
          # @param profile [String]
          # @param configuration [ConfigurationDocument]
          # @return [String]
          # @raise [ValidationError] when the name is not a profile, or it is a variant that turns off a
          #   capability a service it keeps relies on
          def switch!(product_root, profile, configuration:)
            normalized = normalize!(profile, configuration:)
            errors = VariantCheck.reliance_errors(product_root, normalized)
            raise ValidationError, errors unless errors.empty?

            ProfileSelection.write(product_root, normalized)
            normalized
          end

          private

          # @param profile [String]
          # @param configuration [ConfigurationDocument]
          # @return [String]
          def normalize!(profile, configuration:)
            normalized = profile.to_s.strip
            raise ValidationError, ["profile name is blank"] if normalized.empty?
            unless configuration.profile?(normalized)
              raise ValidationError, ["profile #{normalized} not found in local configuration"]
            end

            normalized
          end
        end
      end
    end
  end
end
