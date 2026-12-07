# frozen_string_literal: true

require_relative "../../../workspace/repositories/repository_catalog"
require_relative "../next_step"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Warns when a service of `workspace.yml` has no clone in the product root. The other service
        # checks only look at the clones that exist, and `aethor up` starts only those, so a service added
        # to the pack stays out until `aethor init` clones it.
        class WorkspaceClones
          SCOPE = "pipeline.doctor.checks.workspace_clones"
          CATALOG = ::Aethor::Workspace::Repositories::RepositoryCatalog

          class << self
            # @return [Symbol]
            def id
              :workspace_clones
            end

            # @return [Symbol]
            def section = :services

            # @return [Finding]
            def call
              names = CATALOG.missing_entries.map(&:name)
              return Base.ok(id, ok_message) if names.empty?

              Base.warning(id, I18n.t("#{SCOPE}.missing", count: names.size), next_step(names), details: lines(names))
            end

            private

            # @return [String]
            def ok_message
              CATALOG.entries.empty? ? I18n.t("#{SCOPE}.ok_none") : I18n.t("#{SCOPE}.ok")
            end

            # @param names [Array<String>]
            # @return [Array<String>] one line per service
            def lines(names)
              names.map { |name| I18n.t("#{SCOPE}.line", alias: name) }
            end

            # @param names [Array<String>]
            # @return [NextStep]
            def next_step(names)
              NextStep.new(
                action: I18n.t("#{SCOPE}.action"),
                purpose: I18n.t("#{SCOPE}.purpose", names: names.join(", ")),
              )
            end
          end
        end
      end
    end
  end
end
