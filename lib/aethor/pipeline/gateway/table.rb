# frozen_string_literal: true

require "yaml"

require_relative "../../config/pack_sources"
require_relative "../../workspace/apps/service_manifest"
require_relative "../../workspace/apps/service_manifest/api_versions"

module Aethor
  module Pipeline
    module Gateway
      # The routes of a workspace's API gateway: each path template of each service's OpenAPI documents, with its
      # HTTP methods (+verbs+), its API version and the service (and port) that answers it. Built from the checkouts,
      # so it needs no running service. A path template that two services declare with the same method has no owner:
      # the table refuses it and names both.
      class Table
        HTTP_METHODS = %w[get put post delete options head patch trace].freeze

        # One path template of one service, with the HTTP methods it declares there.
        Route = Data.define(:path, :verbs, :version, :service, :port) do
          # Records in +owners+ that its service owns each of its methods on its path.
          #
          # @param owners [Hash{Array(String, String) => String}] the service of each path and method so far
          # @return [void]
          # @raise [Collision] when another service owns one already
          def claim(owners)
            verbs.each do |verb|
              owner = owners[[path, verb]] ||= service
              raise Collision.of(self, verb, owner) unless owner == service
            end
          end
        end

        # Raised when two services declare the same path template and method.
        class Collision < StandardError
          class << self
            # @param route [Route] the second one
            # @param verb [String]
            # @param owner [String] the service that declared it first
            # @return [Collision]
            def of(route, verb, owner)
              new("#{verb.upcase} #{route.path} is declared by #{owner} and #{route.service}; one path, one service")
            end
          end
        end

        # The routes of one service's checkout.
        Checkout = Data.define(:repository) do
          # @return [Array<Route>] none when the machine lacks it or its +aethor.yml+ is invalid
          def routes
            manifest = Workspace::Apps::ServiceManifest.read(path)
            manifest.valid? ? routes_of(manifest.settings) : []
          end

          # @return [String]
          def path = repository.absolute_path

          private

          def routes_of(settings)
            versions = Workspace::Apps::ServiceManifest::ApiVersions.new(path, settings)
            port = settings.port
            versions.names.flat_map do |version|
              Document.new(file: versions.document(version)).routes(version, self, port)
            end
          end
        end

        # One OpenAPI document of a service.
        Document = Data.define(:file) do
          # @param version [String]
          # @param checkout [Checkout]
          # @param port [Integer]
          # @return [Array<Route>]
          def routes(version, checkout, port)
            service = checkout.repository.name
            paths.filter_map do |template, operations|
              verbs = Document.verbs(operations)
              Route.new(path: template, verbs:, version:, service:, port:) unless verbs.empty?
            end
          end

          class << self
            # @param operations [Object] what a path of the document holds
            # @return [Array<String>] its HTTP methods
            def verbs(operations)
              operations.is_a?(Hash) ? operations.keys.map(&:to_s) & HTTP_METHODS : []
            end
          end

          private

          def paths
            found = (YAML.safe_load_file(file, aliases: true) || {})["paths"] if file && File.file?(file)
            found.is_a?(Hash) ? found : {}
          end
        end

        attr_reader :routes

        class << self
          # @param product_root [String]
          # @return [Table] the routes of the services this machine has, in the order of +workspace.yml+
          # @raise [Collision]
          def build(product_root)
            repositories = Config::PackSources.repositories(product_root).select(&:present?)
            new(repositories.flat_map { |repository| Checkout.new(repository:).routes })
          end
        end

        # @param routes [Array<Route>]
        # @raise [Collision]
        def initialize(routes)
          @routes = routes.freeze
          verify_owners
        end

        # @return [Hash] what the render writes beside the Compose file (+gateway/table.json+)
        def to_h
          { "routes" => routes.map { |route| route.to_h.transform_keys(&:to_s) } }
        end

        private

        def verify_owners
          owners = {}
          routes.each { |route| route.claim(owners) }
        end
      end
    end
  end
end
