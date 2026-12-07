# frozen_string_literal: true

require_relative "errors"
require_relative "plan"
require_relative "plan_entry"

module Aethor
  module Pipeline
    module Reconcile
      # Ecosystem order + aggregation: topo-sort Resource dependencies, observe each,
      # and collect PlanEntries (operator presentation).
      #
      # Local: genuine ecosystem DAG (stack → migrate → app). Planner does not invent
      # actions: each Resource reports its own.
      class Planner
        # Mutable walk state for topological ordering.
        class OrderState
          # @return [Hash{String => Resource}]
          attr_reader :by_id
          # @return [Array<Resource>]
          attr_reader :sorted

          class << self
            # @param resources [Array<Resource>]
            # @return [OrderState]
            def for(resources)
              index = resources.each_with_object({}) do |resource, memo|
                identity = resource.identity.to_s
                raise ValidationError, ["duplicate resource identity #{identity.inspect}"] if memo.key?(identity)

                memo[identity] = resource
              end
              new(index)
            end
          end

          # @param by_id [Hash{String => Resource}]
          def initialize(by_id)
            @by_id = by_id
            @visiting = {}
            @sorted = []
          end

          # @param identity [String]
          # @return [Boolean]
          def sorted?(identity)
            sorted.any? { |item| item.identity.to_s == identity }
          end

          # @param identity [String]
          # @return [Boolean]
          def visiting?(identity)
            @visiting.key?(identity)
          end

          # @param identity [String]
          # @return [void]
          def enter(identity)
            @visiting[identity] = true
          end

          # @param identity [String]
          # @return [void]
          def leave(identity)
            @visiting.delete(identity)
          end

          # @param resource [Resource]
          # @return [void]
          def append(resource)
            @sorted << resource
          end
        end

        class << self
          # @param resources [Array<Resource>]
          # @return [Plan]
          # @raise [ValidationError]
          def build(resources)
            ordered = order(Array(resources))
            Plan.build(entries: ordered.map { |resource| entry_for(resource) })
          end

          private

          def entry_for(resource)
            observation = resource.observe
            PlanEntry.build(identity: resource.identity, action: resource.diff(observation), observation:)
          end

          def order(resources)
            state = OrderState.for(resources)
            DependencyAudit.call!(resources, state.by_id)
            resources.each { |resource| visit(resource, state) }
            state.sorted
          end

          def visit(resource, state)
            identity = resource.identity.to_s
            return if state.sorted?(identity)
            raise ValidationError, ["cyclic resource dependency at #{identity}"] if state.visiting?(identity)

            walk_deps(resource, state, identity)
          end

          def walk_deps(resource, state, identity)
            state.enter(identity)
            resource.dependencies.each { |dep| visit(state.by_id.fetch(dep.to_s), state) }
            state.leave(identity)
            state.append(resource)
          end
        end

        # Collects missing dependency messages for a resource set.
        module DependencyAudit
          module_function

          # @param resources [Array<Resource>]
          # @param by_id [Hash{String => Resource}]
          # @return [void]
          # @raise [ValidationError]
          def call!(resources, by_id)
            missing = resources.flat_map { |resource| missing_for(resource, by_id) }
            raise ValidationError, missing if missing.any?
          end

          # @param resource [Resource]
          # @param by_id [Hash{String => Resource}]
          # @return [Array<String>]
          def missing_for(resource, by_id)
            resource.dependencies.filter_map do |dep|
              next if by_id.key?(dep.to_s)

              "missing dependency #{dep.inspect} for #{resource.identity}"
            end
          end
        end
      end
    end
  end
end
