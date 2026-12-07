# frozen_string_literal: true

require "json"
require "json_schemer"
require "yaml"

module Aethor
  module Workspace
    module Apps
      module ServiceManifest
        # Validates the text of an `aethor.yml` against the service schema. A key the schema does not know
        # is a warning, so a manifest written for a newer schema still loads; anything else the schema
        # rejects is an error.
        module Document
          SCHEMA_PATH = File.join(__dir__, "service-v1.json")
          SCHEMER = JSONSchemer.schema(JSON.parse(File.read(SCHEMA_PATH)))
          UNKNOWN_KEY = %r{/additionalProperties\z}

          # What a reading found: the document (nil when it is not a mapping), the errors and the warnings.
          Reading = Data.define(:document, :errors, :warnings)

          module_function

          # @param body [String] the file
          # @return [Reading]
          def read(body)
            document = YAML.safe_load(body)
            document.is_a?(Hash) ? check(document) : failed("must be a mapping")
          rescue Psych::Exception => error
            failed("is not valid YAML (#{error.message.lines.first.strip})")
          end

          # @param document [Hash]
          # @return [Reading]
          def check(document)
            findings =
              SCHEMER
                .validate(document)
                .group_by { |error| error["schema_pointer"].match?(UNKNOWN_KEY) }
            Reading.new(document:, errors: messages(findings[false]), warnings: messages(findings[true]))
          end

          # @param reason [String]
          # @return [Reading]
          def failed(reason)
            Reading.new(document: nil, errors: ["aethor.yml #{reason}"], warnings: [])
          end

          # @param errors [Array<Hash>, nil] entries of the validator's output
          # @return [Array<String>]
          def messages(errors)
            Array(errors).map { |error| error["error"] }
          end
        end
      end
    end
  end
end
