# frozen_string_literal: true

module Aethor
  module Host
    class ToolInstaller
      # Multi-formula install for package managers that support one transaction.
      class Batch
        class << self
          # True when the active PM supports multi-package install and at least one
          # entry is a non-cask installable formula.
          #
          # @param tools [Array<Aethor::Config::Entries::Tool, Hash>]
          # @return [Boolean]
          def can_batch_install?(tools)
            return false unless Config::PackageManager.supports_batch_install?

            Array(tools).any? { |tool| batchable?(ToolCatalog.normalize(tool)) }
          end

          # Installs missing tools, batching non-cask formulas into one PM transaction
          # when {.can_batch_install?} applies. Casks and non-batchable entries stay
          # one-by-one.
          #
          # @param tools [Array<Aethor::Config::Entries::Tool, Hash>]
          # @return [Hash{Aethor::Config::Entries::Tool => Symbol}, Symbol]
          #   per-tool status map, or +:unavailable+ when the PM is missing
          def install_missing(tools)
            return :unavailable unless Config::PackageManager.available?

            batchable, serial = Array(tools).map { |tool| ToolCatalog.normalize(tool) }.partition do |tool|
              batchable?(tool)
            end
            batch_statuses(batchable).merge(one_by_one(serial))
          end

          # @param tool [Aethor::Config::Entries::Tool]
          # @return [Boolean]
          def batchable?(tool)
            !tool.cask? && tool.formula.is_a?(String)
          end

          private

          def batch_statuses(batchable)
            return one_by_one(batchable) unless batchable.any? && Config::PackageManager.supports_batch_install?

            pending = batchable.reject { |tool| ToolCatalog.present?(tool) }
            existing_statuses(batchable.difference(pending)).merge(install_pending(pending))
          end

          def one_by_one(tools)
            tools.to_h { |tool| [tool, ToolInstaller.install(tool)] }
          end

          def existing_statuses(tools)
            tools.to_h { |tool| [tool, :exists] }
          end

          def install_pending(pending)
            return {} if pending.empty?

            Config::PackageManager.install_all(pending.map(&:formula))
            pending.to_h { |tool| [tool, batch_install_status(tool)] }
          end

          def batch_install_status(tool)
            return :installed if ToolCatalog.present?(tool) || Config::PackageManager.installed?(tool.formula)

            :not_installable
          end
        end
      end
    end
  end
end
