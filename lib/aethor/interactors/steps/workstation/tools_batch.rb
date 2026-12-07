# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../host/tool_installer"

module Aethor
  module Interactors
    module Steps
      module Workstation
        # Runs one package-manager action across configured tools and reports statuses.
        #
        # Subclasses declare +VERB+, +SCOPE+, +INSTALLER_ACTION+
        # (Symbol passed to {Host::ToolInstaller}), plus optional Template Method
        # overrides ({#entries}, {#invoke}, {#start_message}).
        class ToolsBatch < Base
          SUCCESS_STATUSES = %i[installed reinstalled upgraded exists uninstalled absent].freeze
          SHARED_SCOPE = "interactors.steps.workstation.tools_batch"

          def call
            return announce_empty if entries.empty?

            announce_start(entries.size)
            entries.each { |tool| handle(tool) }
          end

          private

          def handle(tool)
            name = tool.name
            spin(spinning_message(name)) do |spinner|
              status = invoke(tool)
              return fail_unavailable(spinner) if status == :unavailable

              finish(spinner, status, name)
            end
          end

          def spinning_message(name)
            translate(:spinning, name: name)
          end

          def finish(spinner, status, name)
            spinner.conclude(SUCCESS_STATUSES.include?(status), message_for(status, name))
          end

          def message_for(status, name)
            scope = self.class::SCOPE
            I18n.t("#{scope}.statuses.#{status}", default: [:"#{scope}.statuses.skipped"], name: name)
          end

          def fail_unavailable(spinner)
            name = Host::ToolInstaller.package_manager_name
            spinner.error(I18n.t("#{SHARED_SCOPE}.required", name: name, verb: verb))
            fail_reported(I18n.t("#{SHARED_SCOPE}.unavailable", name: name))
          end

          def announce_empty
            say_status(:ok, empty_message, :green)
          end

          def announce_start(count)
            say_status(:system, start_message(count), :cyan)
          end

          def verb
            self.class::VERB
          end

          def empty_message
            translate(:empty)
          end

          def entries
            raise(NotImplementedError, "Subclasses must implement the #{__method__} method")
          end

          def invoke(tool)
            Host::ToolInstaller.public_send(installer_action, tool)
          end

          def installer_action
            klass = self.class
            unless klass.const_defined?(:INSTALLER_ACTION, false)
              raise(NotImplementedError, "Subclasses must implement the invoke method or declare INSTALLER_ACTION")
            end

            klass::INSTALLER_ACTION
          end

          def start_message(_count)
            raise(NotImplementedError, "Subclasses must implement the #{__method__} method")
          end
        end
      end
    end
  end
end
