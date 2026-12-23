# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/runtime/platform_stack"

module Aethor
  module Interactors
    module Steps
      module Workstation
        # Deletes the images and databases a former +metadata.name+ of the workspace left, after listing
        # them and asking (Enter is no; +--yes+ accepts). Its volumes are never deleted here: they carry no
        # owner, so `aethor doctor` gives the command instead. A no, or no terminal, deletes nothing.
        class RemoveLeftovers < Base
          SCOPE = "interactors.steps.workstation.remove_leftovers"

          def call
            found = stack.leftovers
            return unless found.removable?

            announce(found)
            case consent.remove_leftovers
            when :accepted then remove(found)
            when :unattended then say_status(:warn, translate(:unattended), :yellow)
            end
          end

          private

          def stack = Pipeline::Runtime::PlatformStack

          def announce(found)
            { images: found.images, databases: found.databases }.each do |kind, items|
              say_status(:warn, translate(kind, items: items.join(", ")), :yellow) unless items.empty?
            end
          end

          def remove(found)
            failed = stack.remove_leftovers(found)
            return say_status(:ok, translate(:removed), :green) if failed.empty?

            say_status(:warn, translate(:failed, items: failed.join(", ")), :yellow)
          end
        end
      end
    end
  end
end
