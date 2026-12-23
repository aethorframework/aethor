# frozen_string_literal: true

module Aethor
  module Workspace
    module Apps
      module ServiceManifest
        # The API versions of one service and where their OpenAPI documents are in its checkout
        # (`swagger/v*/swagger.yaml`, one folder per version). A version is declared by the manifest
        # (`spec.api.versions`, else the one `spec.api.openapi` names) and found by its folder.
        class ApiVersions
          DOCUMENTS = "swagger/v*/swagger.yaml"
          FOLDER = %r{/(v\d+)/swagger\.yaml\z}
          NUMBER = ->(name) { name.delete_prefix("v").to_i }

          # @param path [String] the checkout of the service
          # @param settings [Settings]
          def initialize(path, settings)
            @path = path
            @settings = settings
          end

          # @return [Array<String>] the versions the manifest declares, oldest first
          def declared
            names = settings.versions.map { |version| version["name"] }
            names = [settings.openapi.to_s[FOLDER, 1]].compact if names.empty?
            names.uniq.sort_by(&NUMBER)
          end

          # @return [Array<String>] the versions that have a folder in the checkout, oldest first
          def found
            Dir.glob(File.join(path, DOCUMENTS)).filter_map { |file| file[FOLDER, 1] }.sort_by(&NUMBER)
          end

          # @return [Array<String>] the declared versions, or the found ones when the manifest declares none
          def names
            declared.empty? ? found : declared
          end

          # @param name [String] a version, such as `v1`
          # @return [String, nil] the absolute path of its document when the checkout has it
          def document(name)
            file = File.join(path, "swagger", name, "swagger.yaml")
            file if File.file?(file)
          end

          private

          attr_reader :path, :settings
        end
      end
    end
  end
end
