# frozen_string_literal: true

require_relative "phase"
require_relative "../profile/select"
require_relative "../workspace/prepare"
require_relative "../workspace/write_defaults"
require_relative "../workspace/write_host_defaults"
require_relative "../../../pipeline/pack/active_profile"
require_relative "../../../pipeline/product_root"

module Aethor
  module Interactors
    module Steps
      module Init
        # The host's choices +host.yml+ lacks, the pack (seeded when missing, with what it lacks written) and the
        # local profile.
        class Workspace < Phase
          SCOPE = "interactors.steps.init.workspace"

          # A path as the user would type it: under the home directory, from +~+.
          module HomePath
            module_function

            # @param path [Pathname, String]
            # @return [String]
            def call(path)
              home = Dir.home
              text = path.to_s
              text.start_with?("#{home}/") ? text.sub(home, "~") : text
            end
          end
          private_constant :HomePath

          flow Steps::Workspace::WriteHostDefaults,
            Steps::Workspace::Prepare,
            Steps::Workspace::WriteDefaults,
            Steps::Profile::Select

          private

          # The phase asks what the workspace lacks (the first remote, the profile) and seeds a pack that may not exist
          # yet, so nothing waits for an answer with the lock held: {Steps::Profile::Persist} holds it.
          def hold_workspace = yield

          def summary
            root = Pipeline::ProductRoot.current
            translate(
              :summary,
              root: HomePath.call(root),
              profile: Pipeline::Pack::ActiveProfile.local_name(root),
            )
          end
        end
      end
    end
  end
end
