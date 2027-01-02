# frozen_string_literal: true

require_relative "../../pipeline/runtime/platform_stack"
require_relative "../../pipeline/runtime/start_report"
require_relative "../../workspace/repositories/repository_catalog"
require_relative "spinner_heartbeat"

module Aethor
  module Interactors
    module Concerns
      # Shared refresh → start spinner staging for Steps::Stack::Start / Steps::Stack::SoftStart.
      #
      # Including classes hold the workspace lock ({HoldsWorkspaceLock}) and must expose +#service+ (nil when starting
      # the full stack) and +#install_ca?+, and call {#announce_skipped_services} after the spinner.
      module StagedStackStart
        include SpinnerHeartbeat

        START_PLAN_SCOPE = "interactors.concerns.staged_stack_start"

        private

        # Refreshes compose, then starts with an optional elapsed heartbeat.
        #
        # @param spinner [AethorKit::Spinner::Session]
        # @return [Symbol] +:started+, +:failed+, or other PlatformStack statuses
        def run_staged_start(spinner)
          spinner.update(refreshing_message)
          return :failed unless render == :refreshed

          # The render may have changed what the service depends on: take the rest of it before Compose acts.
          holding_workspace(workspace_claims.start(service:)) { run_compose_start(spinner) }
        end

        # The render is written holding its lock, and only while it renders.
        def render = holding_render { Pipeline::Runtime::PlatformStack.refresh(plan: refresh_plan) }

        def refresh_plan
          Pipeline::Runtime::RenderPlan.build(refresh: true, install_ca: install_ca?)
        end

        # Reports, after the spinner, each service the start left out and why.
        #
        # @return [void]
        def announce_skipped_services
          skipped = Pipeline::Runtime::StartReport.take
          return if skipped.empty?

          skipped.each { |service, reason| say_status(:skipped, skipped_line(service, *reason), :yellow) }
          say_status(:warn, I18n.t("#{START_PLAN_SCOPE}.resolution"), :yellow)
        end

        # Reports, once, the services of workspace.yml that have no clone and so were not started: only
        # `aethor init` clones them. A start of one service says nothing of the others.
        #
        # @return [void]
        def announce_uncloned_services
          return if service

          names = Workspace::Repositories::RepositoryCatalog.missing_entries.map(&:name)
          unless names.empty?
            say_status(:warn, I18n.t("#{START_PLAN_SCOPE}.uncloned", names: names.join(", ")), :yellow)
          end
        end

        def skipped_line(service, kind, detail)
          reason = I18n.t("#{START_PLAN_SCOPE}.#{kind}", detail: Array(detail).join(", "))
          I18n.t("#{START_PLAN_SCOPE}.skipped", service:, reason:)
        end

        def run_compose_start(spinner)
          label = starting_message
          spinner.update(label)
          with_spinner_heartbeat(spinner, label) do
            Pipeline::Runtime::PlatformStack
              .start(**{ plan: Pipeline::Runtime::RenderPlan::RENDERED, service: service }.compact)
          end
        end

        def refreshing_message
          translate(:spinner_refreshing)
        end

        def starting_message
          translate(:spinner)
        end
      end
    end
  end
end
