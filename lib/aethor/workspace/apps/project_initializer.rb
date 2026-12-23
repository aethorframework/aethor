# frozen_string_literal: true

require_relative "../../config/pack_sources"
require_relative "detector"
require_relative "init_steps/init_step"
require_relative "manifest"
require_relative "pipeline_builder"
require_relative "project_initializer/pipeline"

module Aethor
  module Workspace
    module Apps
      # Runs the project-init pipeline for one local repository.
      # Returns an {Outcome}; callers own user-facing output.
      class ProjectInitializer
        # Status of one repository init, with the failing capability id when present.
        Outcome = Data.define(:status, :step) do
          STEP_FAILURE_STATUSES = %i[failed unavailable].freeze
          TERMINAL_STATUSES = %i[unavailable failed].freeze

          class << self
            # @param status [Symbol]
            # @param step [Symbol, nil]
            # @return [Outcome]
            def build(status, step: nil)
              new(status, step)
            end

            # @param step [Symbol]
            # @param status [Symbol]
            # @return [Outcome, nil] outcome when +status+ is terminal
            def terminal_for(step, status)
              build(status, step:) if terminal?(status)
            end

            # @param status [Symbol]
            # @return [Boolean]
            def terminal?(status)
              TERMINAL_STATUSES.include?(status)
            end
          end

          # @return [Boolean] whether +step+ should be shown in failure copy
          def include_step?
            step && STEP_FAILURE_STATUSES.include?(status)
          end

          # @param message [String] already-interpolated status copy
          # @return [String]
          def format_message(message)
            return message unless include_step?

            I18n.t(
              "interactors.steps.repositories.projects_batch.with_step",
              message: message.delete_suffix("."),
              step: step,
            )
          end
        end

        STATUSES = [
          :initialized,
          :skipped,
          :unsupported,
          :failed,
          :unavailable,
        ].freeze

        class << self
          # @return [Array<Aethor::Config::Entries::Repository>]
          def entries
            Aethor::Config::PackSources.repositories
          end

          # @return [Array<Aethor::Config::Entries::Repository>] repos present on disk
          def present_entries
            entries.select { |entry| present?(entry) }
          end

          # @param repo [Aethor::Config::Entries::Repository]
          # @return [Boolean]
          def present?(repo)
            repo.present?
          end

          # @param repo [Aethor::Config::Entries::Repository]
          # @param skip_platform_containers [Boolean] (required) skip redundant platform-stack
          #   Containers/AppBoot after SoftStart
          # @yield [step] capability id before each step runs
          # @return [Outcome]
          def install(repo, skip_platform_containers:, &block)
            new(repo, skip_platform_containers:).install(&block)
          end
        end

        # @param repo [Aethor::Config::Entries::Repository]
        # @param skip_platform_containers [Boolean]
        def initialize(repo, skip_platform_containers:)
          @repo = repo
          @skip_platform_containers = skip_platform_containers
        end

        # @yield [step] capability id before each step runs
        # @return [Outcome]
        def install(&block)
          path = repo.absolute_path
          return Outcome.build(:skipped) unless Dir.exist?(path)

          Pipeline.new(repo:, path:, skip_platform_containers:).run(&block)
        end

        private

        attr_reader :repo, :skip_platform_containers
      end
    end
  end
end
