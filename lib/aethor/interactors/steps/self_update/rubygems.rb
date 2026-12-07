# frozen_string_literal: true

require_relative "../../../adapters/registry"
require_relative "../../base"
require_relative "gem_update"
require_relative "package_versions"
require_relative "versions"

module Aethor
  module Interactors
    module Steps
      module SelfUpdate
        # Updates a RubyGems installation with +gem update+ (or only reports with +--check+).
        class Rubygems < ::Aethor::Interactors::Base
          include Versions

          SCOPE = "interactors.commands.root.self_update"
          FAILURE_KEYS = { permission_denied: :permission_denied }.freeze

          def call
            rows = version_rows
            outdated = rows.select(&:outdated?)
            return nothing_to_update(rows) if outdated.empty?
            return fail_update_available if context.check

            update(outdated.map(&:name))
          end

          private

          def gem_update
            context.gem_update || Interactors::Steps::SelfUpdate::GemUpdate.new
          end

          def update(names)
            result = spin(translate(:updating, names: names.join(" "))) { |session| run_update(session, names) }
            say(result.output) if verbose?
            check_status(result.status)
            announce_updated(names)
          end

          def run_update(session, names)
            gem_update.call(names).tap do |result|
              if result.status == :updated
                session.success(translate(:updated))
              else
                session.error(translate(:update_failed))
              end
            end
          end

          # The spinner already said the update failed; only a cause with its own advice
          # (+permission_denied+) is worth a second line.
          def check_status(status)
            return if status == :updated

            if (key = FAILURE_KEYS[status])
              runtime_manager = Aethor::Adapters::Registry.default_adapter(:runtime_managers).command
              context.fail!(error: translate(key, runtime_manager:))
            else
              fail_reported(translate(:update_failed))
            end
          end

          def announce_updated(names)
            names.each do |name|
              say_status(
                :ok,
                translate(
                  :now_at,
                  name:,
                  version: Interactors::Steps::SelfUpdate::PackageVersions::InstalledVersions.newest(name),
                ),
                :green,
              )
            end
            say_status(:next, translate(:run_doctor), :cyan)
            reshim
          end

          def reshim
            updater = gem_update
            return unless updater.managed_ruby?
            return if updater.reshim

            say_status(:warn, translate(:reshim_failed, tool: updater.ruby_manager.command), :yellow)
          end
        end
      end
    end
  end
end
