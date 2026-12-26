# frozen_string_literal: true

require_relative "../../../pipeline/rendering/workspace_apps/schema"
require_relative "../service_manifest"

module Aethor
  module Workspace
    module Apps
      module ServiceManifest
        # The development image of a service's checkout: the file its `aethor.yml` names (+spec.build.file+), else
        # the first of {BUILD_FILES} the checkout has, else +Dockerfile.dev+. The stage it builds
        # (+spec.build.target+) and the script the image starts are the image's own concern.
        AppFiles = Data.define(:path, :settings) do
          # @return [String] relative to the checkout
          def build_file
            settings.build_file || candidates.first || BUILD_FILES.first
          end

          # @return [Array<String>] the development images the checkout has when its `aethor.yml` names none and it
          #   has more than one; aethor builds the first
          def ambiguous
            settings.build_file || candidates.size < 2 ? [] : candidates
          end

          # @return [Array<String>] the names of an earlier release the service still uses
          def legacy
            settings.legacy_build_key ? ["spec.build.#{LEGACY_BUILD_KEY}"] : []
          end

          private

          def candidates
            BUILD_FILES.select { |name| File.file?(File.join(path, name)) }
          end

          class << self
            # @param path [String] the checkout
            # @return [AppFiles]
            def read(path)
              new(path:, settings: ServiceManifest.read(path).settings)
            end
          end
        end

        # The names of a development image aethor finds without `spec.build.file`, in order: the one aethorify
        # writes, then the neutral and the extension forms editors and update bots recognise.
        BUILD_FILES = [
          Pipeline::Rendering::WorkspaceApps::Schema::BUILD_FILE,
          "Containerfile.dev",
          "dev.dockerfile",
          "dev.containerfile",
        ].freeze
      end
    end
  end
end
