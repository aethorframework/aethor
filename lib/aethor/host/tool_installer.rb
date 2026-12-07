# frozen_string_literal: true

require "forwardable"

require_relative "../config/package_manager"
require_relative "tool_catalog"
require_relative "tool_installer/action"
require_relative "tool_installer/batch"

module Aethor
  module Host
    # Installs, reinstalls, or upgrades a single tool via the configured package manager.
    # Returns a status symbol only; callers own user-facing output.
    #
    # Listing/flatten helpers live on {ToolCatalog}; this class owns per-tool actions
    # and optional multi-formula {.install_missing} for package managers that batch.
    class ToolInstaller
      STATUSES = [
        :exists,
        :installed,
        :reinstalled,
        :upgraded,
        :uninstalled,
        :absent,
        :failed,
        :not_installable,
        :unavailable,
      ].freeze

      class << self
        extend Forwardable

        # @see ToolCatalog
        def_delegators "::Aethor::Host::ToolCatalog", :roots, :present?

        # @see Batch
        def_delegators "::Aethor::Host::ToolInstaller::Batch", :can_batch_install?, :install_missing, :batchable?

        # Install order across all roots (each tool is its own order).
        # @return [Array<Aethor::Config::Entries::Tool>]
        def entries
          roots.flat_map(&:install_order)
        end

        # @return [Array<Aethor::Config::Entries::Tool>]
        def missing_entries
          entries.reject { |entry| present?(entry) }
        end

        # @param tool [Aethor::Config::Entries::Tool, Hash]
        # @return [Symbol] one of {STATUSES}
        def install(tool)
          Action.new(ToolCatalog.normalize(tool)).install
        end

        # @param tool [Aethor::Config::Entries::Tool, Hash]
        # @return [Symbol] one of {STATUSES}
        def uninstall(tool)
          Action.new(ToolCatalog.normalize(tool)).uninstall
        end

        # @param tool [Aethor::Config::Entries::Tool, Hash]
        # @return [Symbol] one of {STATUSES}
        def reinstall(tool)
          Action.new(ToolCatalog.normalize(tool)).reinstall
        end

        # @param tool [Aethor::Config::Entries::Tool, Hash]
        # @return [Symbol] one of {STATUSES}
        def upgrade(tool)
          Action.new(ToolCatalog.normalize(tool)).upgrade
        end

        # @return [String] configured package manager name
        def package_manager_name
          Aethor::Config::PackageManager.name
        end
      end
    end
  end
end
