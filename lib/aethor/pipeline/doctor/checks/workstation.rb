# frozen_string_literal: true

require_relative "../../../host/tool_installer"
require_relative "../../../config/runtime_manager"
require_relative "../../product_root"
require_relative "../../pack/loader"
require_relative "../../pack/errors"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Checks that the host tools and the runtime manager of +host:+ in +local.yml+ are on
        # PATH. A pack that still has the retired +workstation.yml+ is an error, so its tools are not ignored.
        class Workstation
          SCOPE = "pipeline.doctor.checks.workstation"

          class << self
            # @return [Symbol]
            def id
              :workstation
            end

            # @return [Symbol]
            def section = :machine

            # @return [Finding]
            def call
              ::Aethor::Pipeline::Pack::Loader.refuse_retired_files(ProductRoot.current)
              presence_finding
            rescue ::Aethor::Pipeline::Pack::ValidationError => error
              schema_error([error.message])
            end

            private

            def schema_error(errors)
              Base.error(id, errors.join("; "), I18n.t("#{SCOPE}.schema_resolution"))
            end

            def presence_finding
              missing = missing_tool_labels
              return Base.ok(id, I18n.t("#{SCOPE}.ok"), note: I18n.t("#{SCOPE}.note")) if missing.empty?

              Base.warning(id, I18n.t("#{SCOPE}.missing", tools: missing.join(", ")), repairs: [:install_tools])
            end

            def missing_tool_labels
              host_missing = ::Aethor::Host::ToolInstaller.entries.filter_map do |tool|
                tool_label(tool) unless ::Aethor::Host::ToolInstaller.present?(tool)
              end

              runtime_missing = if ::Aethor::Config::RuntimeManager.available?
                []
              else
                [::Aethor::Config::RuntimeManager.name]
              end

              host_missing + runtime_missing
            end

            # @return [String] the tool, and the adapter that needs it when one does (`docker (runtime docker)`)
            def tool_label(tool)
              name = tool.name
              needed_by = tool.required_by
              needed_by ? I18n.t("#{SCOPE}.needed_by", tool: name, adapter: needed_by) : name
            end
          end
        end
      end
    end
  end
end
