# frozen_string_literal: true

require_relative "../../base"
require_relative "../workspace/lock"
require_relative "../../concerns/holds_workspace_lock"
require_relative "../../../pipeline/pack/active_profile"
require_relative "../../../pipeline/pack/errors"
require_relative "../../../pipeline/pack/loader"
require_relative "../../../pipeline/product_root"

module Aethor
  module Interactors
    module Steps
      module Profile
        # Persists a local pack profile selection under `.aethor/state/profile`.
        #
        # Consent when PROFILE is omitted lives in {Cli::Commands::Profile::Switch};
        # this interactor requires a resolved +context.profile+. Switching changes what the next render is made of, so
        # it holds the workspace lock while it writes.
        class Switch < ::Aethor::Interactors::Base
          include Interactors::Concerns::HoldsWorkspaceLock

          SCOPE = "interactors.steps.profile.switch"

          def call
            name = normalized_profile_name
            return fail_missing unless name

            persist_profile(name)
          rescue Pipeline::Pack::ValidationError => error
            fail_validation(error)
          end

          private

          def normalized_profile_name
            name = context.profile.to_s.strip
            name unless name.empty?
          end

          def persist_profile(name)
            holding_workspace(workspace_claims.definition) do
              root = Pipeline::ProductRoot.require_pack!
              stage = Pipeline::Pack::Loader.load(root).local_configuration
              announce_switch(Pipeline::Pack::ActiveProfile.switch!(root, name, configuration: stage))
              Steps::Workspace::Lock.refresh(self)
            end
          end

          def announce_switch(selected)
            say_status(:ok, translate(:switched, name: selected), :green)
            say_status(:warn, translate(:no_provision), :yellow)
          end

          # The command prints the error once (Cli::Concerns::Execution).
          def fail_missing
            context.fail!(error: translate(:missing))
          end

          def fail_validation(error)
            context.fail!(error: error.message)
          end
        end
      end
    end
  end
end
