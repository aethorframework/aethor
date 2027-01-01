# frozen_string_literal: true

require_relative "../../extensions"
require_relative "../pack/errors"
require_relative "../pack/loader"
require_relative "../product_root"
require_relative "finding"
require_relative "next_step"
require_relative "report"
require_relative "schema"
require_relative "section"
require_relative "checks/workspace"
require_relative "checks/platform"
require_relative "checks/profile"
require_relative "checks/resolution"
require_relative "checks/graph"
require_relative "checks/modules"
require_relative "checks/networking"
require_relative "checks/host_file"
require_relative "checks/local_configuration"
require_relative "checks/tls_ca"
require_relative "checks/observability"
require_relative "checks/lock"
require_relative "checks/runtime"
require_relative "checks/images"
require_relative "checks/compose_artifact"
require_relative "checks/container_drift"
require_relative "checks/render_drift"
require_relative "checks/renamed_stacks"
require_relative "checks/detached_containers"
require_relative "checks/busy_ports"
require_relative "checks/former_name_leftovers"
require_relative "checks/workspace_apps"
require_relative "checks/workspace_clones"
require_relative "checks/workspace_standardize"
require_relative "checks/workspace_manifest"
require_relative "checks/discovery"
require_relative "checks/gateway"
require_relative "checks/workstation"
require_relative "checks/unsupported_configurations"
require_relative "checks/base"

module Aethor
  module Pipeline
    module Doctor
      # Runs platform health diagnostics across configuration, graph, and runtime layers.
      #
      # Runs the built-in checks, then the checks registered by extensions.
      class Engine
        SCOPE = "pipeline.doctor.engine"
        # In the order of their sections ({Section::ORDER}).
        LOCAL_CHECKS = [
          Checks::Workspace,
          Checks::Platform,
          Checks::Profile,
          Checks::Resolution,
          Checks::Graph,
          Checks::Modules,
          Checks::Networking,
          Checks::Observability,
          Checks::UnsupportedConfigurations,
          Checks::LocalConfiguration,
          Checks::HostFile,
          Checks::Workstation,
          Checks::TlsCa,
          Checks::Lock,
          Checks::Runtime,
          Checks::Images,
          Checks::ComposeArtifact,
          Checks::RenderDrift,
          Checks::ContainerDrift,
          Checks::RenamedStacks,
          Checks::DetachedContainers,
          Checks::BusyPorts,
          Checks::FormerNameLeftovers,
          Checks::WorkspaceClones,
          Checks::WorkspaceApps,
          Checks::WorkspaceStandardize,
          Checks::WorkspaceManifest,
          Checks::Discovery,
          Checks::Gateway,
        ].freeze

        # Runs one check, converting raised errors into error findings.
        module CheckInvoker
          module_function

          # @param check [Class]
          # @return [Finding] in the section of the check
          def call(check)
            found(check).with(section: Section.of(check))
          end

          # @param check [Class]
          # @return [Finding]
          def found(check)
            check.call
          rescue StandardError => error
            Checks::Base.error(check.id, error.message)
          end

          # @param check [Class]
          # @param observer [#started, #finished]
          # @return [Finding]
          def observed(check, observer)
            observer.started(check.id)
            call(check).tap { |finding| observer.finished(finding) }
          end
        end
        private_constant :CheckInvoker

        # Default observer for {#run}: ignores progress.
        module SilentObserver
          module_function

          # @param _id [Symbol] check id about to run
          # @return [void]
          def started(_id); end

          # @param _finding [Finding] finding of the check that just ran
          # @return [void]
          def finished(_finding); end
        end

        class << self
          # @param observer [#started, #finished] told about each check as it runs
          # @return [Report]
          def run(observer = SilentObserver)
            new.run(observer)
          end

          # @return [Array<Class>]
          def checks
            built_in_checks + Extensions.doctor_check_classes
          end

          # @return [Boolean] whether the current pack still has a retired entry (a +local.yml+)
          def retired?
            Pack::Loader.refuse_retired_files(ProductRoot.current)
            false
          rescue Pack::ValidationError
            true
          end

          # @return [Report]
          def missing_pack_report
            Report.new(
              findings: [
                Checks::Base.error(
                  :pack,
                  I18n.t("#{SCOPE}.missing"),
                  %i[init elsewhere].map do |step|
                    NextStep.new(
                      action: I18n.t("#{SCOPE}.#{step}.action"),
                      purpose: I18n.t("#{SCOPE}.#{step}.purpose"),
                    )
                  end,
                ),
              ],
            )
          end

          private

          def built_in_checks
            LOCAL_CHECKS
          end
        end

        # @param observer [#started, #finished] told about each check before and after it runs
        # @return [Report]
        def run(observer = SilentObserver)
          return missing_pack(observer) unless ProductRoot.pack?

          Report.new(findings: runnable.map { |check| CheckInvoker.observed(check, observer) })
        end

        private

        # Every check, but on a pack with a retired entry (a +local.yml+): the one that names it, since every
        # other would fail on the same refusal.
        def runnable
          klass = self.class
          klass.retired? ? [Checks::LocalConfiguration] : klass.checks
        end

        # The observer is told about the finding too, so the report shows it.
        def missing_pack(observer)
          self
            .class
            .missing_pack_report
            .tap { |report| report.findings.each { |finding| observer.finished(finding) } }
        end
      end
    end
  end
end
