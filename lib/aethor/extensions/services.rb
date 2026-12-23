# frozen_string_literal: true

require_relative "../config/pack_sources"
require_relative "../workspace/apps/service_manifest"
require_relative "../workspace/apps/service_manifest/api_versions"
require_relative "service"

module Aethor
  module Extensions
    # The services of a workspace, for extensions: the ones of +workspace.yml+ that this machine does not skip,
    # each with its checkout, how it names itself and its API versions.
    module Services
      module_function

      # Reads the services of the pack at +product_root+ without changing the current product root.
      #
      # @param product_root [String] a directory with a +.aethor/workspace.yml+
      # @return [Array<Service>] in the order of +workspace.yml+
      # @raise [Aethor::Workspace::Binding::InstallationError] when the installation is bound to another product
      #   root (an extension that turns the binding off with +policy(:installation_binding, false)+ is exempt)
      # @raise [Aethor::Pipeline::Pack::ValidationError] when +product_root+ is not a pack
      # @raise [Aethor::Pipeline::Pack::Workspace::ValidationError] when its +workspace.yml+ is invalid
      def for(product_root)
        Config::PackSources.repositories(product_root).map { |repository| service_of(repository) }
      end

      # @param repository [Aethor::Config::Entries::Repository]
      # @return [Service]
      def service_of(repository)
        path = repository.absolute_path
        manifest = Workspace::Apps::ServiceManifest.read(path)
        Service.new(
          **identity_of(repository),
          path:,
          present: repository.present?,
          api_versions: api_versions(path, manifest.settings),
          valid: manifest.valid?,
          errors: manifest.errors,
        )
      end

      # @param repository [Aethor::Config::Entries::Repository]
      # @return [Hash{Symbol => String, nil}] the name, display name and description
      def identity_of(repository)
        presentation = repository.presentation
        { name: repository.name, display_name: presentation.display_name, description: presentation.description }
      end

      # @param path [String] the checkout
      # @param settings [Aethor::Workspace::Apps::ServiceManifest::Settings]
      # @return [Array<Service::ApiVersion>]
      def api_versions(path, settings)
        versions = Workspace::Apps::ServiceManifest::ApiVersions.new(path, settings)
        versions.names.map { |name| Service::ApiVersion.new(name:, document: versions.document(name)) }
      end
    end
  end
end
