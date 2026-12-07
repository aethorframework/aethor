# frozen_string_literal: true

require "fileutils"

require_relative "errors"
require_relative "loader"
require_relative "paths"
require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      # Reads/writes the active local profile name under `.aethor/state/profile`.
      module ActiveProfile
        class << self
          # @param product_root [String]
          # @return [String, nil]
          def local_name(product_root)
            read_local_name(product_root)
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
          # @raise [ValidationError]
          def switch!(product_root, profile, configuration:)
            normalized = normalize!(profile, configuration:)
            write_local_name!(product_root, normalized)
            normalized
          end

          private

          # @param product_root [String]
          # @return [String, nil]
          def read_local_name(product_root)
            path = Paths.active_profile_path(product_root)
            return unless File.file?(path)

            name = File.read(path).strip
            name unless name.empty?
          end

          # @param product_root [String]
          # @param profile [String]
          # @return [void]
          def write_local_name!(product_root, profile)
            path = Paths.active_profile_path(product_root)
            FileUtils.mkdir_p(File.dirname(path))
            File.write(path, "#{profile}\n")
          end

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
