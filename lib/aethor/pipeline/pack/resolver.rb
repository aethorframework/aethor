# frozen_string_literal: true

require_relative "../../extensions"
require_relative "../modules/bindings/errors"
require_relative "../modules/bindings/validator"
require_relative "active_profile"
require_relative "binding"
require_relative "errors"
require_relative "loader"
require_relative "local_resolution"
require_relative "resolved_capability"
require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      # Resolution result for a pack configuration (no platform.yml): the selected profile
      # resolved into capability bindings.
      class Resolved
        # One resolved capability leaf from a selected profile.
        Capability = ResolvedCapability

        # Workspace / configuration identity.
        Context = Data.define(:workspace_name, :configuration_name, :profile_name)
        # Runtime surface selected by the configuration.
        Surface = Data.define(:runtime, :network, :repositories)
        # Resolved capability graph for the profile.
        Graph = Data.define(:capabilities, :modules)

        attr_reader :context, :surface, :graph

        # @param context [Context]
        # @param surface [Surface]
        # @param graph [Graph]
        def initialize(context:, surface:, graph:)
          @context = context
          @surface = surface
          @graph = graph
          freeze
        end

        # @return [String]
        def workspace_name = context.workspace_name

        # @return [String]
        def configuration_name = context.configuration_name

        # @return [String]
        def profile_name = context.profile_name

        # @return [Pack::PlatformDocument::Runtime]
        def runtime = surface.runtime

        # @return [Pack::PlatformDocument::Network, nil]
        def network = surface.network

        # @return [Array]
        def repositories = surface.repositories

        # @return [Array<Capability>]
        def capabilities = graph.capabilities

        # @return [Array<String>]
        def modules = graph.modules

        # Inputs to build a Resolved from a loaded configuration document and profile, with the product root the
        # pack is in. Extension resolvers receive the same request (with an empty profile name).
        Request = Data.define(:workspace, :configuration_document, :configuration_name, :profile_name, :product_root)

        class << self
          # @param request [Request]
          # @return [Resolved]
          def from_configuration(request)
            LocalResolution.new(request).to_resolved
          end

          # @param binding [Binding]
          # @return [Capability]
          def capability_from(binding)
            Capability.new(
              id: binding.capability_id,
              facet: binding.facet,
              module_name: binding.module_name,
              provider_name: binding.provider_name,
              version: binding.version,
              sizing: binding.sizing,
            )
          end

          # @param profile_body [Hash]
          # @return [Array<Binding>]
          def flatten_bindings(profile_body)
            profile_body.flat_map do |key, value|
              key == :observability ? value.values : [value]
            end
          end
        end
      end

      # Resolves pack configurations without platform.yml.
      #
      # +local+ selects a profile into module/provider bindings. A configuration that belongs to
      # an extension kind is resolved by the resolver of that kind.
      class Resolver
        class << self
          # @param product_root [String]
          # @param configuration [String]
          # @param profile [String, nil] ignored for configurations of an extension kind
          # @return [Object]
          # @raise [ValidationError]
          def resolve(product_root, configuration: Schema::LOCAL_CONFIGURATION, profile: nil)
            new(Loader.load(product_root), configuration:, profile:).resolve
          end
        end

        # @param bundle [Bundle]
        # @param configuration [String]
        # @param profile [String, nil]
        def initialize(bundle, configuration: Schema::LOCAL_CONFIGURATION, profile: nil)
          @bundle = bundle
          @configuration_name = configuration.to_s
          @requested_profile = profile
        end

        # @return [Object]
        # @raise [ValidationError]
        # @raise [Modules::Bindings::AdapterError]
        def resolve
          document = fetch_configuration
          return resolve_extension(document) unless document.local?

          build_resolved(document, select_profile(document)).tap do |resolved|
            Modules::Bindings::Validator.validate(resolved)
          end
        end

        def build_resolved(configuration_document, profile_name)
          Resolved.from_configuration(request(configuration_document, profile_name))
        end

        private

        attr_reader :bundle, :configuration_name, :requested_profile

        def request(configuration_document, profile_name)
          Resolved::Request.new(
            workspace: bundle.workspace,
            configuration_document:,
            configuration_name:,
            profile_name:,
            product_root: bundle.product_root,
          )
        end

        def resolve_extension(document)
          Extensions.configuration_kind(document.mode).resolver.call(request(document, ""))
        end

        def fetch_configuration
          bundle.configurations.fetch(configuration_name) do
            raise ValidationError.unsupported_configuration(configuration_name) if unsupported?

            raise ValidationError, ["unknown configuration #{configuration_name}"]
          end
        end

        def unsupported?
          bundle.unsupported_configurations.include?(configuration_name)
        end

        # Chooses the requested profile, the active one for +local+, or +default+.
        def select_profile(configuration_document)
          chosen = resolve_profile_name(configuration_document)
          return chosen if configuration_document.profile?(chosen)

          default = Schema::DEFAULT_PROFILE_NAME
          return default if configuration_document.profile?(default)

          raise ValidationError, ["profile #{chosen} not found in configuration #{configuration_name}"]
        end

        def resolve_profile_name(configuration_document)
          explicit = requested_profile.to_s
          return explicit unless explicit.empty?

          ActiveProfile.name(bundle.product_root, configuration: configuration_document)
        end
      end
    end
  end
end
