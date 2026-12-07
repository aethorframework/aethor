# frozen_string_literal: true

require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      module Workspace
        # Immutable representation of a validated workspace definition.
        class Document
          # Workspace metadata fields.
          Metadata = Data.define(:name, :display_name, :description)
          # Flat repository view derived from a service (repo_alias is the service name).
          Repository = Data.define(:repo_alias, :remote, :branch, :discovery_register, :display_name, :description) do
            # @return [Boolean]
            def discovery_register?
              discovery_register
            end
          end
          # Document identity.
          Identity = Data.define(:api_version, :metadata)
          # Git source declared under `services.<name>.repository`.
          RepositorySource = Data.define(:remote, :branch)
          # Service entry keyed by its identity in `services:`.
          Service = Data.define(:name, :repository, :discovery_register, :display_name, :description) do
            # @return [Repository] flat repository view keyed by the service name
            def to_repository
              Repository.new(
                repo_alias: name,
                remote: repository.remote,
                branch: repository.branch,
                discovery_register:,
                display_name:,
                description:,
              )
            end
          end
          # Service list.
          Catalog = Data.define(:services)

          attr_reader :identity, :catalog

          # @param identity [Identity]
          # @param catalog [Catalog]
          def initialize(identity:, catalog:)
            @identity = identity
            @catalog = catalog
            freeze
          end

          # @return [String]
          def api_version = identity.api_version

          # @return [Metadata]
          def metadata = identity.metadata

          # @return [Array<Service>]
          def services = catalog.services

          # Repositories derived from services (service name becomes the repository alias).
          # @return [Array<Repository>]
          def repositories = services.map(&:to_repository)

          # @param names [Array<String>] service names
          # @return [Document] this document without those services
          def without(names)
            return self if names.empty?

            self.class.compose(
              api_version:,
              metadata:,
              services: services.reject { |service| names.include?(service.name) },
            )
          end

          class << self
            # @param raw [Hash]
            # @return [Document]
            def build(raw)
              new(identity: build_identity(raw), catalog: build_catalog(raw))
            end

            # @param api_version [String]
            # @param metadata [Metadata]
            # @param services [Array<Service>]
            # @return [Document]
            def compose(api_version:, metadata:, services:)
              new(
                identity: Identity.new(api_version:, metadata:),
                catalog: Catalog.new(services: services.freeze),
              )
            end

            private

            def build_identity(raw)
              meta = raw.fetch(:metadata)
              Identity.new(
                api_version: raw.fetch(:apiVersion),
                metadata: Metadata.new(
                  name: meta.fetch(:name),
                  display_name: meta[:displayName],
                  description: meta[:description],
                ),
              )
            end

            def build_catalog(raw)
              Catalog.new(services: raw.fetch(:services).map { |name, entry| build_service(name, entry) })
            end

            def build_service(name, raw)
              Service.new(
                name: name.to_s,
                repository: build_repository_source(raw.fetch(:repository)),
                discovery_register: discovery_register_flag(raw[:discovery]),
                display_name: raw[:displayName],
                description: raw[:description],
              )
            end

            def build_repository_source(raw)
              RepositorySource.new(remote: raw.fetch(:remote), branch: raw[:branch] || Schema::DEFAULT_BRANCH)
            end

            # @param section [Hash, nil]
            # @return [Boolean]
            def discovery_register_flag(section)
              return true unless section.is_a?(Hash)
              return true unless section.key?(:register)

              section[:register] != false
            end
          end
        end
      end
    end
  end
end
