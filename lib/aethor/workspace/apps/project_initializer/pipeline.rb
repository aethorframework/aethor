# frozen_string_literal: true

module Aethor
  module Workspace
    module Apps
      class ProjectInitializer
        # Resolves and runs the capability pipeline for one repository path.
        class Pipeline
          # Resolved type and filtered capability list for one repo path.
          Plan = Data.define(:project_type, :pipeline) do
            def unsupported?
              project_type == Workspace::Apps::Detector::UNKNOWN && pipeline.empty?
            end
          end

          # @param repo [Aethor::Config::Entries::Repository]
          # @param path [String]
          # @param skip_platform_containers [Boolean]
          def initialize(repo:, path:, skip_platform_containers:)
            @repo = repo
            @path = path
            @skip_platform_containers = skip_platform_containers
            @context = nil
          end

          # @yield [step] capability id before each step runs
          # @return [Outcome]
          def run(&block)
            plan = build_plan
            return Outcome.build(:unsupported) if plan.unsupported?

            first_terminal(plan, &block) || Outcome.build(:initialized)
          end

          private

          attr_reader :repo, :path, :skip_platform_containers, :context

          def build_plan
            manifest = Workspace::Apps::Manifest.load(path)
            project_type = manifest&.project_type || Workspace::Apps::Detector.detect(path)
            Plan.new(project_type:, pipeline: build_pipeline(project_type, manifest))
          end

          def build_pipeline(project_type, manifest)
            Workspace::Apps::PipelineBuilder.build(path:, project_type:, repo:, manifest:)
          end

          def context_for(project_type)
            Context.new(repo:, path:, project_type:, skip_platform_containers:)
          end

          def first_terminal(plan, &block)
            @context = context_for(plan.project_type)
            plan.pipeline.each do |capability|
              outcome = run_capability(capability, &block)
              return outcome if outcome
            end
            nil
          end

          def run_capability(capability, &block)
            step = capability.id
            announce(step, &block)
            Outcome.terminal_for(step, capability.call(context))
          end

          def announce(step)
            yield(step) if block_given?
          end
        end
      end
    end
  end
end
