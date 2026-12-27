# frozen_string_literal: true

require_relative "../../../support/yaml_writer"
require_relative "../../../workspace/apps/service_manifest"

module Aethor
  module Pipeline
    module Pack
      module Migration
        # The key of an earlier release in one service's `aethor.yml`, renamed to this release's:
        # +spec.build.dockerfile+ to +spec.build.file+, keeping its value and comment.
        AppRename = Data.define(:path) do
          # @return [Array<Step>] what it changes; none for a service on this release's names
          def steps
            renames_key? ? [Step.new(:update, manifest_path, "spec.build.file")] : []
          end

          # @return [void]
          def apply!
            return unless renames_key?

            Support::YamlWriter.update(manifest_path) do |writer|
              writer.rename(["spec", "build", manifest::LEGACY_BUILD_KEY], "file")
            end
          end

          private

          def manifest = ::Aethor::Workspace::Apps::ServiceManifest

          def manifest_path = File.join(path, manifest::FILE)

          def renames_key? = manifest.read(path).settings.legacy_build_key
        end
      end
    end
  end
end
