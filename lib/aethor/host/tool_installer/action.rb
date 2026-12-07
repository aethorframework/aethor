# frozen_string_literal: true

module Aethor
  module Host
    class ToolInstaller
      # Per-tool install, uninstall, reinstall, and upgrade against the active package manager.
      class Action
        # @param tool [Aethor::Config::Entries::Tool]
        def initialize(tool)
          @tool = tool
        end

        # @return [Symbol] +:exists+, +:installed+, +:not_installable+, or +:unavailable+
        def install
          return :exists if present?

          with_package_manager do
            with_installable { run_package(:install) ? :installed : :not_installable }
          end
        end

        # @return [Symbol] +:uninstalled+, +:absent+, +:failed+, +:not_installable+, or +:unavailable+
        def uninstall
          with_package_manager do
            when_present(:absent) { with_installable { uninstall_managed_formula } }
          end
        end

        # @return [Symbol] +:reinstalled+, +:failed+, +:not_installable+, or +:unavailable+
        def reinstall
          with_package_manager do
            with_installable do
              next :failed if uninstall_before_reinstall == :failed

              run_package(:install) ? :reinstalled : :not_installable
            end
          end
        end

        # @return [Symbol] +:upgraded+, +:failed+, +:not_installable+, or +:unavailable+
        def upgrade
          with_package_manager do
            when_present(:failed) do
              with_installable { run_package(:upgrade) ? :upgraded : :not_installable }
            end
          end
        end

        private

        attr_reader :tool

        def present?
          tool.present?
        end

        def package_manager
          Config::PackageManager
        end

        def uninstall_before_reinstall
          return unless present? && package_manager.installed?(tool.formula)

          run_package(:uninstall) ? nil : :failed
        end

        def uninstall_managed_formula
          return :absent unless package_manager.installed?(tool.formula)

          run_package(:uninstall) ? :uninstalled : :failed
        end

        def run_package(action)
          operation = tool.cask? ? :"#{action}_cask" : action
          package_manager.public_send(operation, tool.formula)
        end

        def with_package_manager
          return :unavailable unless package_manager.available?

          yield
        end

        def with_installable
          return :not_installable unless tool.formula.is_a?(String)

          yield
        end

        def when_present(early_status)
          return early_status unless present?

          yield
        end
      end
    end
  end
end
