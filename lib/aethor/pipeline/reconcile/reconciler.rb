# frozen_string_literal: true

require_relative "checkpoint"
require_relative "errors"
require_relative "planner"
require_relative "state_store"

module Aethor
  module Pipeline
    module Reconcile
      # Executes a plan, writing apply checkpoints for resume after failure.
      class Reconciler
        # Bundles apply inputs so the public API stays narrow.
        Request = Data.define(:product_root, :target, :resources, :plan)

        class << self
          # @param request [Request]
          # @return [Plan]
          # @raise [Error]
          def apply(request)
            plan = request.plan || Planner.build(request.resources)
            return plan if plan.empty?

            persist_success(request, plan, apply_with_checkpoint(request, plan))
            plan
          end

          private

          def apply_with_checkpoint(request, plan)
            target = request.target
            store = StateStore.new(request.product_root, target)
            checkpoint = resume_or_start(store, target, plan)
            Session.new(plan, request.resources, checkpoint, store).run
            checkpoint
          end

          def persist_success(request, _plan, checkpoint)
            store = StateStore.new(request.product_root, request.target)
            checkpoint.mark_apply_succeeded
            store.save(checkpoint)
          end

          def resume_or_start(store, target, plan)
            existing = store.load
            return existing if resumable?(existing, plan)

            Checkpoint.start(target, plan, revision: next_revision(existing))
          end

          def resumable?(existing, plan)
            return false unless existing
            return false if existing.status == :succeeded

            planned = plan.mutating_entries.map(&:identity)
            existing.resources.keys.intersect?(planned)
          end

          def next_revision(existing)
            existing ? existing.revision + 1 : 1
          end
        end

        # Applies mutating entries against a checkpoint store.
        class Session
          # @param plan [Plan]
          # @param resources [Array<Resource>]
          # @param checkpoint [Checkpoint]
          # @param store [StateStore]
          def initialize(plan, resources, checkpoint, store)
            @plan = plan
            @index = resources.to_h { |resource| [resource.identity.to_s, resource] }
            @checkpoint = checkpoint
            @store = store
          end

          # @return [void]
          def run
            @plan.mutating_entries.each { |entry| process(entry) }
          end

          private

          def process(entry)
            return if @checkpoint.succeeded?(entry.identity)

            reconcile_entry(entry)
          end

          def reconcile_entry(entry)
            invoke(entry)
            mark_ok(entry)
          rescue Error => error
            mark_failed(entry, error)
            raise
          end

          def invoke(entry)
            identity = entry.identity
            resource = @index.fetch(identity) { raise Error, ["plan entry #{identity} has no resource"] }
            resource.reconcile(entry.action)
          end

          def mark_ok(entry)
            @checkpoint.mark_succeeded(entry)
            persist
          end

          def mark_failed(entry, error)
            @checkpoint.mark_failed(entry, error.messages.join("; "))
            persist
          end

          def persist
            @store.save(@checkpoint)
          end
        end
      end
    end
  end
end
