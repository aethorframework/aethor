# frozen_string_literal: true

require_relative "tools_batch"
require_relative "../../concerns/docker_engine_ensure"
require_relative "../../../workspace/bootstrapped_marker"
require_relative "../../../host/tool_installer"

module Aethor
  module Interactors
    module Steps
      module Workstation
        # Installs the host tools of `host.tools` in `local.yml` when missing.
        #
        # With a package manager that batches, missing non-cask formulas install in one elevated transaction
        # ({Host::ToolInstaller.install_missing}); the others install per tool.
        class InstallTools < ::Aethor::Interactors::Steps::Workstation::ToolsBatch
          include Interactors::Concerns::DockerEngineEnsure

          VERB = "install"
          INSTALLER_ACTION = :install
          SCOPE = "interactors.steps.workstation.install_tools"

          def call
            context.tools_installed = entries.size
            install_tools
            ensure_docker_engine!
          end

          private

          def install_tools
            return announce_empty if entries.empty?

            announce_start(entries.size)
            if Host::ToolInstaller.can_batch_install?(entries)
              install_tools_batched
            else
              entries.each { |tool| handle(tool) }
            end
          end

          def install_tools_batched
            outcomes = run_batch_install(entries.size)
            return if context.failure?

            report_batch_outcomes(outcomes)
          end

          def run_batch_install(count)
            spin(translate(:batch_spinning, count: count)) do |spinner|
              finish_batch_spin(spinner, count)
            end
          end

          def finish_batch_spin(spinner, count)
            outcomes = Host::ToolInstaller.install_missing(entries)
            return fail_unavailable(spinner) if outcomes == :unavailable

            spinner.success(translate(:batch_done, count: count))
            outcomes
          end

          def report_batch_outcomes(outcomes)
            outcomes.each do |tool, status|
              invalidate_bootstrap if status == :installed
              announce_tool_outcome(tool.name, status)
            end
          end

          def announce_tool_outcome(name, status)
            ok = SUCCESS_STATUSES.include?(status)
            say_status(
              ok ? :ok : :warn,
              AethorKit::Spinner.compose_status(spinning_message(name), message_for(status, name)),
              ok ? :green : :yellow,
            )
          end

          def entries
            @_entries ||= Host::ToolInstaller.missing_entries
          end

          def invoke(tool)
            status = super
            invalidate_bootstrap if status == :installed
            status
          end

          def invalidate_bootstrap
            Aethor::Workspace::BootstrappedMarker.clear!
            context.bootstrap_dirty = true
          end

          def start_message(count)
            translate(:start, count: count)
          end
        end
      end
    end
  end
end
