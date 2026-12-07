# frozen_string_literal: true

module Aethor
  module Workspace
    module Apps
      module ServiceManifest
        # What is wrong with the `spec.api` of a manifest, compared with the OpenAPI documents the service has
        # (`swagger/v*/swagger.yaml`, one folder per API version). `aethorify init` is what writes it right.
        class ApiCheck
          # One finding: its +kind+ (a symbol, the key of its message) and the +detail+ the message shows.
          Problem = Data.define(:kind, :detail)

          # Names a list of versions for a message.
          module Listing
            module_function

            # @param versions [Array<String>]
            # @return [String] the versions, or `none`
            def of(versions)
              versions.empty? ? "none" : versions.join(", ")
            end
          end

          DOCUMENTS = "swagger/v*/swagger.yaml"
          FOLDER = %r{/(v\d+)/swagger\.yaml\z}

          # @param path [String] the checkout of the service
          # @param settings [Settings]
          def initialize(path, settings)
            @path = path
            @settings = settings
          end

          # @return [Array<Problem>]
          def problems
            [*duplicates, *unlisted, *drift]
          end

          private

          attr_reader :path, :settings

          def duplicates
            names = settings.versions.map { |version| version["name"] }
            names
              .tally
              .select { |_, count| count > 1 }
              .keys.map { |name| Problem.new(:duplicate_version, name) }
          end

          # @return [Array<Problem>] the current document, when the versions do not list it
          def unlisted
            listed = settings.versions.map { |version| version["openapi"] }
            current = settings.openapi
            return [] if listed.empty? || listed.include?(current)

            [Problem.new(:openapi_not_listed, current.to_s)]
          end

          # @return [Array<Problem>] a difference between the versions declared and the folders found
          def drift
            declared = declared_versions
            found = found_versions
            return [] if declared == found

            [Problem.new(:versions_drift, "declared #{Listing.of(declared)}, found #{Listing.of(found)}")]
          end

          # @return [Array<String>] the versions the manifest declares: `versions`, or the one `openapi` names
          def declared_versions
            names = settings.versions.map { |version| version["name"] }
            names = [settings.openapi.to_s[FOLDER, 1]].compact if names.empty?
            names.sort_by { |name| name.delete_prefix("v").to_i }.uniq
          end

          # @return [Array<String>]
          def found_versions
            Dir
              .glob(File.join(path, DOCUMENTS))
              .filter_map { |file| file[FOLDER, 1] }
              .sort_by { |name| name.delete_prefix("v").to_i }
          end
        end
      end
    end
  end
end
