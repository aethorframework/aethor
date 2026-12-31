# frozen_string_literal: true

require_relative "../../../workspace/apps/detector"
require_relative "../../../workspace/apps/ruby_version"
require_relative "../../../workspace/apps/service_manifest"
require_relative "../../../workspace/apps/service_manifest/app_files"
require_relative "../../networking/ingress_wiring"
require_relative "schema"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # Builds Compose service hashes for present Rails workspace repos with Dockerfile.dev.
        class FragmentBuilder
          # Omitted-repo skip for soft remediation (FragmentBuilder callers / doctor WorkspaceApps).
          Skip = Data.define(:repo_alias, :path, :reason)

          # Fragment result: services keyed by alias (symbols) plus skip list.
          Result = Data.define(:services, :skips) do
            # @return [Hash] compose document fragment ({ services: … })
            def compose_document
              { services: services }
            end
          end

          class << self
            # @param config [BuildConfig]
            # @return [Result]
            def build(config)
              new(config).build
            end
          end

          # Inputs for building workspace-app compose fragments.
          BuildConfig = Data.define(
            :repositories,
            :workspace_name,
            :network_domain,
            :credentials,
            :discovery_enabled,
          )

          # @param config [BuildConfig]
          def initialize(config)
            @config = config
          end

          # @return [Result]
          def build
            services = {}
            skips = []
            sorted_repositories.each { |repo| register(services, skips, repo) }
            Result.new(services:, skips:)
          end

          private

          attr_reader :config

          # @return [Array]
          def sorted_repositories
            config.repositories.sort_by { |repo| repo.name.to_s }
          end

          # @return [String]
          def network_domain
            Domain.normalize(config.network_domain)
          end

          # @param services [Hash]
          # @param skips [Array<Skip>]
          # @param repo [#name, #absolute_path, #present?, #discovery_register?, #identity]
          # @return [void]
          def register(services, skips, repo)
            case Candidate.evaluate(repo)
            in { skip: Skip => skip }
              skips << skip
            in { settings: }
              services[repo.name.to_sym] = ServiceFactory.build(request_for(repo, settings))
            end
          end

          # @param repo [#name, #absolute_path, #discovery_register?, #identity]
          # @param settings [Aethor::Workspace::Apps::ServiceManifest::Settings]
          # @return [ServiceFactory::Request]
          def request_for(repo, settings)
            ServiceFactory::Request.new(
              repo_alias: repo.name,
              path: repo.absolute_path,
              workspace_name: config.workspace_name,
              network_domain:,
              credentials: config.credentials,
              discovery_enabled: config.discovery_enabled,
              service_register: repo.discovery_register?,
              identity: repo.identity,
              settings:,
            )
          end
        end

        # Normalizes compose host domain strings for ingress routes.
        module Domain
          module_function

          # @param domain [String, nil]
          # @return [String]
          def normalize(domain)
            value = domain.to_s
            value.empty? ? "localhost" : value
          end
        end

        # Classifies a workspace repo for inclusion or skip.
        module Candidate
          # Evaluation outcome: a Skip, or nil when the repo should be rendered with its +settings+ (the
          # values of its `aethor.yml`, or the defaults).
          Outcome = Data.define(:skip, :settings)

          module_function

          # Why a workspace repo is not rendered: a +code+ for a page, and the +text+ a command prints.
          Problem = Data.define(:code, :text)

          # @param repo [#name, #absolute_path, #present?]
          # @return [Outcome]
          def evaluate(repo)
            path = repo.absolute_path
            problem = problem(repo, path)
            return Outcome.new(skip(repo, path, problem.text), nil) if problem

            Outcome.new(nil, Aethor::Workspace::Apps::ServiceManifest.read(path).settings)
          end

          # @param repo [#name, #absolute_path, #present?]
          # @return [Symbol, nil] +:not_cloned+, +:not_rails+, +:invalid_manifest+ or +:missing_build_file+ when the
          #   repo is not rendered; nil when it is
          def reason(repo) = problem(repo, repo.absolute_path)&.code

          # @param repo [#name, #absolute_path, #present?]
          # @param path [String]
          # @return [Problem, nil] why the repo is not rendered, or nil
          def problem(repo, path)
            return Problem.new(:not_cloned, "repository not present on disk") unless repo.present?
            unless Aethor::Workspace::Apps::Detector.detect(path) == Aethor::Workspace::Apps::Detector::RAILS
              return Problem.new(:not_rails, "not a Rails application")
            end

            manifest_problem(path)
          end

          # @param path [String]
          # @return [Problem, nil] why the service cannot be rendered from its `aethor.yml` and its
          #   development image, or nil
          def manifest_problem(path)
            manifest = Aethor::Workspace::Apps::ServiceManifest.read(path)
            file = Aethor::Workspace::Apps::ServiceManifest::FILE
            return Problem.new(:invalid_manifest, "invalid #{file}: #{manifest.errors.first}") unless manifest.valid?

            missing_build_file(path, manifest.settings)
          end

          # @return [Problem, nil] the development image the checkout lacks, or nil
          def missing_build_file(path, settings)
            build_file = Aethor::Workspace::Apps::ServiceManifest::AppFiles.new(path:, settings:).build_file
            return if File.file?(File.join(path, build_file))

            Problem.new(:missing_build_file, "missing #{build_file} (#{Schema::REMEDIATION_CONTRACT})")
          end

          # @param repo [#name]
          # @param path [String]
          # @param reason [String]
          # @return [FragmentBuilder::Skip]
          def skip(repo, path, reason)
            FragmentBuilder::Skip.new(repo_alias: repo.name, path:, reason:)
          end
        end

        # Builds one Compose service definition for a dockerized Rails app.
        module ServiceFactory
          # Inputs for a single workspace app Compose service.
          Request = Data.define(
            :repo_alias,
            :path,
            :workspace_name,
            :network_domain,
            :credentials,
            :discovery_enabled,
            :service_register,
            :identity,
            :settings,
          )

          HEALTHY = { condition: "service_healthy" }.freeze

          module_function

          # @param request [Request]
          # @return [Hash]
          def build(request)
            path = request.path
            settings = request.settings
            domain = request.network_domain
            port = settings.port
            {
              build: build_section(path, settings).merge(labels: owner_labels(request)),
              restart: Rendering::Schema::RESTART_POLICY,
              environment: environment(request, domain),
              volumes: ["#{path}:#{settings.workdir}"],
              networks: [Schema::NETWORK_KEY],
              depends_on: depends_on(request),
              healthcheck: Schema::Health.healthcheck(port:, path: settings.health),
              **Networking::IngressWiring.route(host: "#{request.repo_alias}.#{domain}", port:),
            }
          end

          # @param path [String]
          # @param settings [Aethor::Workspace::Apps::ServiceManifest::Settings]
          # @return [Hash]
          def build_section(path, settings)
            {
              context: path,
              dockerfile: Aethor::Workspace::Apps::ServiceManifest::AppFiles.new(path:, settings:).build_file,
              target: settings.target,
              args: { RUBY_VERSION: ruby_version(path) },
            }.compact
          end

          # @param request [Request]
          # @return [Hash{String => String}] the product root and the workspace name the image is built for
          def owner_labels(request)
            {
              Rendering::Schema::ROOT_LABEL => Pipeline::ProductRoot.current,
              Rendering::Schema::NAME_LABEL => request.workspace_name,
            }
          end

          # @param path [String]
          # @return [String, nil] bare version (+ruby-4.0.10+ in +.ruby-version+ gives +4.0.10+)
          def ruby_version(path)
            Aethor::Workspace::Apps::RubyVersion.read(path)
          end

          # @param request [Request]
          # @param domain [String]
          # @return [Hash]
          def environment(request, domain)
            database_environment(request)
              .merge(Schema::ENV_RAILS_DEVELOPMENT_HOSTS => rails_development_hosts(request, domain))
              .merge(discovery_environment(request), identity_environment(request))
          end

          # @param request [Request]
          # @return [Hash] the name and description the workspace declares for the service
          def identity_environment(request)
            identity = request.identity
            {
              Schema::ENV_SERVICE_DISPLAY_NAME => identity[:display_name],
              Schema::ENV_SERVICE_DESCRIPTION => identity[:description],
            }.compact
          end

          # The ingress uses `{alias}.{domain}`; discovery and Compose east-west traffic use bare `{alias}`.
          #
          # @param request [Request]
          # @param domain [String]
          # @return [String]
          def rails_development_hosts(request, domain)
            [".#{domain}", request.repo_alias.to_s].join(",")
          end

          # @param request [Request]
          # @return [Hash]
          def discovery_environment(request)
            return {} unless request.discovery_enabled

            Schema::Discovery.adapter.app_environment.merge(
              Schema::ENV_SERVICE_NAME => request.repo_alias.to_s,
              Schema::ENV_SERVICE_REGISTER => request.service_register ? "true" : "false",
            )
          end

          # @param request [Request]
          # @return [Hash] the services that must be healthy first: the database, unless the service has
          #   none, and discovery
          def depends_on(request)
            deps = request.settings.database? ? { Schema::Database.service_name.to_sym => HEALTHY } : {}
            return deps unless request.discovery_enabled

            deps.merge(Schema::Discovery.service_name.to_sym => HEALTHY)
          end

          # @param request [Request]
          # @return [Hash] +DATABASE_URL+, unless the service has no database
          def database_environment(request)
            request.settings.database? ? { Schema::ENV_DATABASE_URL => database_url(request) } : {}
          end

          # @param request [Request]
          # @return [String]
          def database_url(request)
            credentials = request.credentials
            db = "#{request.workspace_name}_#{request.repo_alias}_development"
            Schema::Database.adapter.url(user: credentials.user, password: credentials.password, database: db)
          end
        end

        # Merges workspace-app Compose fragments into an accumulator document.
        module ComposeMerge
          module_function

          # @param merged [Hash]
          # @param context [ComposeContext]
          # @return [void]
          def apply(merged, context)
            sites = StaticSites.placements(context)
            AppsPortal.apply(merged, context, sites:) if merge_apps(merged, context)
            StaticSites.render(merged, sites, StaticSites.hosting(context.view.static_hosting))
          end

          # Merges the services of the workspace apps, with no portal.
          #
          # @param merged [Hash]
          # @param context [ComposeContext]
          # @return [Boolean] whether there were services to merge
          def merge_apps(merged, context)
            view = context.view
            result = FragmentBuilder.build(
              FragmentBuilder::BuildConfig.new(
                repositories: ::Aethor::Workspace::Repositories::RepositoryCatalog.entries,
                workspace_name: view.workspace_name,
                network_domain: view.network_domain || "localhost",
                credentials: view.credentials,
                discovery_enabled: view.modules.include?(Schema::Discovery.service_name),
              ),
            )
            return false if result.services.empty?

            DocumentSectionMerger.merge!(merged, result.compose_document)
            true
          end
        end
      end
    end
  end
end
