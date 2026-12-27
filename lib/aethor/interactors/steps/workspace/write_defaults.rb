# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/pack/migration"
require_relative "../../../pipeline/product_root"
require_relative "../../../support/yaml_writer"

module Aethor
  module Interactors
    module Steps
      module Workspace
        # Writes what a pack and the host lack for aethor to run them, from its packaged defaults (the contract of a
        # +workspace.yml+ that lacks it, the host's choices +host.yml+ does not make), so the files say what runs.
        class WriteDefaults < ::Aethor::Interactors::Base
          SCOPE = "interactors.steps.workspace.write_defaults"

          # @return [void]
          def call
            write if plan.defaults?
          rescue Support::YamlWriter::Refused => refusal
            say_status(:warn, translate(:refused, reason: refusal.message), :yellow)
          rescue Pipeline::Pack::ValidationError => invalid
            context.fail!(error: invalid.message)
          end

          private

          def plan
            @plan ||= Pipeline::Pack::Migration.plan(Pipeline::ProductRoot.require_pack!)
          end

          def write
            plan.write_defaults!
            announce(plan.steps.map { |step| [step.action, step.label] }, plan.notes)
          end

          def announce(changes, notes)
            changes.each { |action, label| say_status(action, label, :green) }
            notes.each { |note| say_status(:note, note, :yellow) }
          end
        end
      end
    end
  end
end
