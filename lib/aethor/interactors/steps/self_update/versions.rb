# frozen_string_literal: true

require_relative "../../base"
require_relative "package_versions"
require_relative "../../../support/gem_server"

module Aethor
  module Interactors
    module Steps
      module SelfUpdate
        # Version lookup and per-package report lines shared by the self-update steps.
        module Versions
          ROW_LINES = {
            outdated: [:outdated, :outdated, :yellow],
            current: [:current, :up_to_date, :green],
            unpublished: [:unknown, :not_published, :yellow],
          }.freeze

          private

          def package_versions
            context.package_versions || Interactors::Steps::SelfUpdate::PackageVersions.new
          end

          # @return [Array<Interactors::Steps::SelfUpdate::PackageVersions::Row>]
          def version_rows
            rows = package_versions.rows
            rows.each { |row| say_status(*row_line(row)) }
            rows
          rescue Support::GemServer::Unavailable
            context.fail!(error: translate(:unavailable))
          end

          def row_line(row)
            label, key, color = ROW_LINES.fetch(row.state)
            [label, translate(key, **row.line_attrs(translate(:not_installed))), color]
          end

          # Final line when nothing needs updating: an unpublished package is not "up to date".
          def nothing_to_update(rows)
            key = rows.all?(&:published?) ? :all_up_to_date : :nothing_to_update
            say_status(:ok, translate(key), :green)
          end

          def fail_update_available
            context.fail!(error: translate(:update_available))
          end
        end
      end
    end
  end
end
