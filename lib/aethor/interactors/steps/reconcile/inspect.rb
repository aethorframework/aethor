# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/pack/loader"
require_relative "../../concerns/reconcile_support"

module Aethor
  module Interactors
    module Steps
      module Reconcile
        # Prints desired local target + observed resource summary (`aethor status -v`).
        class Inspect < ::Aethor::Interactors::Base
          include Interactors::Concerns::ReconcileSupport

          SCOPE = "interactors.steps.reconcile.inspect"

          # The line that names the target: its instance only when it has one, which the local configuration
          # never does.
          module TargetLine
            module_function

            # @return [Symbol] the message key
            def key(target)
              target.instance ? :target_with_instance : :target
            end

            # @return [Hash] the values of the message
            def fields(target)
              { configuration: target.configuration, profile: target.profile, instance: target.instance_segment }
            end
          end

          # @return [void]
          def call
            target = local_target!
            stage_doc = load_stage(target.configuration)
            announce_target(target, stage_doc)
            TargetResources.for(target).each { |resource| announce_observation(resource) }
          end

          private

          def load_stage(stage)
            Pipeline::Pack::Loader.load(Pipeline::ProductRoot.current).configurations.fetch(stage)
          rescue Pipeline::Pack::ValidationError, KeyError => error
            context.fail!(error: error.message)
          end

          def announce_target(target, stage_doc)
            say_status(:inspect, target.label, :green)
            say translate(TargetLine.key(target), **TargetLine.fields(target))
            announce_policy(stage_doc)
          end

          def announce_policy(stage_doc)
            policy = stage_doc.policy
            return say translate(:policy_missing) unless policy

            say translate(
              :policy,
              lifecycle: policy.lifecycle,
              destroy: policy.destroy,
              domain_pattern: policy.domain_pattern || "-",
            )
          end

          def announce_observation(resource)
            say translate(:resource, **resource.observe.inspect_attrs)
          rescue Pipeline::Reconcile::Error => error
            context.fail!(error: error.message)
          end
        end
      end
    end
  end
end
