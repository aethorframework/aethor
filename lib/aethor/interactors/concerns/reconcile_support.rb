# frozen_string_literal: true

require_relative "../../pipeline/pack/schema"
require_relative "../../pipeline/product_root"
require_relative "../../pipeline/reconcile/dockerized_apps"
require_relative "../../pipeline/reconcile/engine"
require_relative "../../pipeline/reconcile/errors"
require_relative "../../pipeline/reconcile/execution_mode"
require_relative "../../workspace/binding/installation_errors"

module Aethor
  module Interactors
    module Concerns
      # Pack/target/plan helpers for the local reconcile entries.
      #
      # Presentation stays in the command interactors.
      module ReconcileSupport
        # One-line plan/diff entry rendering shared by the plan and diff presenters.
        module EntryLine
          module_function

          # @param entry [Pipeline::Reconcile::PlanEntry]
          # @return [String]
          def render(entry)
            "#{entry.identity}: #{entry.action} (#{entry.observation.status})"
          end
        end

        # Reconcile resources for a target under the current product root.
        module TargetResources
          module_function

          # @param target [Pipeline::Reconcile::Target]
          # @return [Array]
          def for(target)
            root = Pipeline::ProductRoot.current
            Pipeline::Reconcile::Engine.resources_for(
              root,
              target:,
              app_aliases: Pipeline::Reconcile::DockerizedApps.aliases(root),
            )
          end

          # Applies the reconcile plan for +target+ (no precomputed plan).
          #
          # @param target [Pipeline::Reconcile::Target]
          # @return [Pipeline::Reconcile::Plan]
          def apply(target)
            request = Pipeline::Reconcile::Reconciler::Request.new(
              product_root: Pipeline::ProductRoot.current,
              target:,
              resources: self.for(target),
              plan: nil,
            )
            Pipeline::Reconcile::Engine.apply(request)
          end
        end

        private

        # The pack must exist and be one this installation may use: durable, and the workspace it is bound to
        # ({Pipeline::ProductRoot.require_pack!}), as for every other command on a pack.
        def ensure_pack!
          return context.fail!(error: translate(:missing_pack)) unless Pipeline::ProductRoot.pack?

          Pipeline::ProductRoot.require_pack!
        rescue Pipeline::Pack::ValidationError, Aethor::Workspace::Binding::InstallationError => error
          context.fail!(error: error.message)
        end

        def configuration_name
          context.configuration.to_s
        end

        def profile_name
          explicit = context.profile.to_s.strip
          explicit.empty? ? Pipeline::Pack::Schema::DEFAULT_PROFILE_NAME : explicit
        end

        def build_target!
          unless Pipeline::Reconcile::ExecutionMode.local?(configuration_name)
            context.fail!(error: I18n.t("pipeline.pack.errors.unsupported_configuration", name: configuration_name))
          end

          Pipeline::Reconcile::Engine.target(configuration: configuration_name, profile: profile_name)
        rescue Pipeline::Reconcile::ValidationError => error
          context.fail!(error: error.message)
        end

        # Ensures a pack is present and resolves a local reconcile target.
        #
        # @return [Pipeline::Reconcile::LocalTarget]
        def local_target!
          ensure_pack!
          build_target!
        end

        def build_plan!(target)
          Pipeline::Reconcile::Engine.plan(resources: TargetResources.for(target))
        rescue Pipeline::Reconcile::ValidationError, Pipeline::Reconcile::Error => error
          context.fail!(error: error.message)
        end
      end
    end
  end
end
