# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/previous_stack_retire"
require_relative "../../../workspace/binding/installation_errors"
require_relative "../../../workspace/binding/installation_state"
require_relative "../../../pipeline/pack/initializer"
require_relative "../../../pipeline/pack/loader"
require_relative "../../../pipeline/product_root"

module Aethor
  module Interactors
    module Steps
      module Workspace
        # Copies `examples/workspace-pack/` into the product-root `.aethor/` pack (R1).
        class Seed < ::Aethor::Interactors::Base
          include Interactors::Concerns::PreviousStackRetire

          SCOPE = "interactors.steps.workspace.seed"

          # @return [void]
          def call
            previous = Aethor::Workspace::Binding::InstallationState.bound_root
            announce(seed_pack)
            announce_rebind(previous)
          rescue Pipeline::Pack::ValidationError, Aethor::Workspace::Binding::InstallationError => error
            context.fail!(error: error.message)
          end

          private

          def seed_pack
            binding = option?(:rebind) ? :move : :keep
            Pipeline::Pack::Initializer.call(Pipeline::ProductRoot.current, mode:, binding:)
          end

          def mode
            option?(:force) ? Pipeline::Pack::Initializer::MODE_REPLACE : Pipeline::Pack::Initializer::MODE_CREATE
          end

          def announce(pack_dir)
            bundle = Pipeline::Pack::Loader.load(Pipeline::ProductRoot.current)
            say_status(:create, pack_dir, :green)
            say translate(:created, workspace: bundle.workspace.metadata.name, path: pack_dir)
          end

          # Tells the operator when the seed moved the installation binding away from +previous+, and stops the
          # stacks that workspace started.
          def announce_rebind(previous)
            current = Aethor::Workspace::Binding::InstallationState.bound_root
            return unless previous && current && previous != current

            say_status(:rebind, translate(:rebound, previous:, current:), :yellow)
            retire_previous_stacks(previous)
          end

          def option?(name)
            options.fetch(name.to_s, false) || options.fetch(name, false)
          end

          def options
            context.options || {}
          end
        end
      end
    end
  end
end
