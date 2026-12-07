# frozen_string_literal: true

require_relative "../../extensions"
require_relative "../runtime/platform_stack"
require_relative "../pack/schema"
require_relative "errors"
require_relative "pins/store"
require_relative "planner"
require_relative "reconciler"
require_relative "resources/app_migrate"
require_relative "resources/app_workload"
require_relative "resources/local_stack"
require_relative "target"

module Aethor
  module Pipeline
    module Reconcile
      # Resource factory + plan/apply façade.
      #
      # Owns construction of local DAG resources. Resources of other configurations come
      # from the inventory of the extension kind that owns the target.
      class Engine
        # Options for local-stack / app resource construction.
        #
        # +ca_trust+ is +:install+ (opt-in OS trust-store install) or +:skip+.
        LocalOptions = Data.define(:stack, :ca_trust, :app_aliases, :pins, :store) do
          # @param attrs [Hash] +:stack+ (class), +:ca_trust+, +:app_aliases+ (Array<String>),
          #   +:pins+ (Pins::Store::Effective, nil), +:store+ (Pins::Store, nil)
          def initialize(**attrs)
            fields = {
              stack: ::Aethor::Pipeline::Runtime::PlatformStack,
              ca_trust: :skip,
              pins: nil,
              store: nil,
            }.merge(attrs)
            super(**fields, app_aliases: Array(fields[:app_aliases]).map(&:to_s))
          end

          # @return [Boolean]
          def app_resources?
            app_aliases.any? && pins && store
          end
        end

        class << self
          # @param options [LocalOptions, nil]
          # @return [Array<Resource>]
          def local_resources(options = LocalOptions.new)
            stack_resource = Resources::LocalStack.new(stack: options.stack, ca_trust: options.ca_trust)
            return [stack_resource] unless options.app_resources?

            [stack_resource, *app_pair_resources(options)]
          end

          # @param configuration [String, Symbol]
          # @param kind [Symbol, String, nil] extension kind owning a non-local configuration
          # @param selector [Hash] +:profile+ for local; the kind defines the others
          # @return [#local_mode?]
          def target(configuration:, kind: nil, **selector)
            Target.build(configuration:, kind:, **selector)
          end

          # @param resources [Array<Resource>]
          # @return [Plan]
          def plan(resources:)
            Planner.build(resources)
          end

          # @param request [Reconciler::Request]
          # @return [Plan]
          def apply(request)
            Reconciler.apply(request)
          end

          # Configuration-aware Resource catalog (local Compose path or the inventory of the target's kind).
          #
          # @param product_root [String]
          # @param target [Target]
          # @param options [Hash] {LocalOptions} keywords, used only for local
          # @return [Array<Resource>]
          def resources_for(product_root, target:, **options)
            return extension_resources_for(product_root, target:) unless target.local_mode?

            local_resources_for(Pins::Store.new(product_root, target), LocalOptions.new(**options))
          end

          # Builds pin-aware local resources for a target.
          #
          # @param store [Pins::Store] pin store scoped to the product root and target
          # @param options [LocalOptions]
          # @return [Array<Resource>]
          def local_resources_for(store, options)
            local_resources(options.with(pins: store.merge, store:))
          end

          # Resource catalog of an extension kind.
          #
          # @param product_root [String]
          # @param target [#kind]
          # @return [Array<Resource>]
          # @raise [ValidationError] when no installed kind owns the target
          def extension_resources_for(product_root, target:)
            kind = Extensions.configuration_kind(target.kind)
            raise ValidationError.unsupported_configuration(target.configuration) unless kind

            kind.inventory.build(product_root, target:)
          end

          private

          def app_pair_resources(options)
            pins = options.pins
            store = options.store
            stack = options.stack
            options.app_aliases.flat_map do |app_alias|
              [
                Resources::AppMigrate.new(app_alias:, pins:, store:, stack:),
                Resources::AppWorkload.new(app_alias:, pins:, store:, stack:),
              ]
            end
          end
        end
      end
    end
  end
end
