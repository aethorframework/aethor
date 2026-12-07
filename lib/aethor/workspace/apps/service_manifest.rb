# frozen_string_literal: true

require_relative "service_manifest/document"
require_relative "service_manifest/settings"

module Aethor
  module Workspace
    module Apps
      # The `aethor.yml` at the root of a service: what the service is and what it needs. A service with no
      # file is rendered from the defaults, so the file is never required.
      module ServiceManifest
        FILE = "aethor.yml"

        # What reading a service's manifest found. +settings+ are the defaults when the file is missing or
        # has errors; +present+ tells the first case from the others.
        Result = Data.define(:settings, :errors, :warnings, :present) do
          # @return [Boolean] whether the service may be rendered: no file, or a file without errors
          def valid?
            errors.empty?
          end
        end

        module_function

        # @param path [String] the checkout of the service
        # @return [Result]
        def read(path)
          file = File.join(path, FILE)
          unless File.file?(file)
            return Result.new(settings: Settings.defaults, errors: [], warnings: [], present: false)
          end

          reading = Document.read(File.read(file))
          Result.new(
            settings: settings_of(reading),
            errors: reading.errors,
            warnings: reading.warnings,
            present: true,
          )
        end

        # @param reading [Document::Reading]
        # @return [Settings]
        def settings_of(reading)
          return Settings.defaults unless reading.errors.empty?

          document = reading.document
          Settings.from(document.fetch("spec", {}), document.fetch("metadata", {}))
        end
      end
    end
  end
end
