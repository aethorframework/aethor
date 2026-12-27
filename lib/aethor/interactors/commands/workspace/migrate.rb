# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/pack/errors"
require_relative "../../../pipeline/pack/migration"
require_relative "../../../pipeline/product_root"
require_relative "../../../support/yaml_writer"

module Aethor
  module Interactors
    module Commands
      module Workspace
        # Writes aethor's packaged defaults where the files lack them and renames the names of an earlier release in
        # the services (`aethor migrate`), or only says what it would do (+--dry-run+).
        class Migrate < Base
          SCOPE = "interactors.commands.workspace.migrate"

          def call
            migrate(Pipeline::Pack::Migration.plan(Pipeline::ProductRoot.require_pack!))
          rescue Pipeline::Pack::ValidationError, Support::YamlWriter::Refused => error
            context.fail!(error: error.message)
          end

          private

          def migrate(plan)
            return say_status(:ok, translate(:nothing), :green) unless plan.needed?

            announce(plan)
            options[:dry_run] ? say_status(:ok, translate(:dry_run), :cyan) : apply(plan)
          end

          def announce(plan)
            plan.steps.each { |step| say_status(step.action, step.label, :green) }
            plan.notes.each { |note| say_status(:note, note, :yellow) }
          end

          def apply(plan)
            plan.apply!
            say_status(:ok, translate(:migrated), :green)
          end
        end
      end
    end
  end
end
