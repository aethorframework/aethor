# frozen_string_literal: true

require_relative "../../base"
require_relative "persist"
require_relative "../../../workspace/binding/installation_errors"
require_relative "../../../pipeline/pack/active_profile"
require_relative "../../../pipeline/pack/errors"
require_relative "../../../pipeline/pack/loader"
require_relative "../../../pipeline/pack/schema"
require_relative "../../../pipeline/product_root"

module Aethor
  module Interactors
    module Steps
      module Profile
        # Chooses the local profile for +aethor init+: +--profile+, else the stored
        # profile, else the pack's default ({Cli::Consent#profile}, which asks only
        # when the pack has no default and several profiles). A new choice is
        # persisted; a cancelled one halts init.
        class Select < Base
          SCOPE = "interactors.steps.profile.select"

          # Candidate profile names plus the preferred default.
          ChoiceSet = Data.define(:names, :default) do
            class << self
              # @param root [Pathname, String] product root
              # @return [ChoiceSet]
              def for_pack(root)
                stage = Pipeline::Pack::Loader.load(root).local_configuration
                new(names: stage.profiles.keys.sort, default: Pipeline::Pack::Schema::DEFAULT_PROFILE_NAME)
              end
            end

            # @return [Boolean]
            def default_offered?
              names.include?(default)
            end

            # @return [String, nil] the profile to take without asking: the default when the pack has one
            #   (or no profiles at all), the only one when there is one; nil when the user has to pick
            def automatic
              return default if default_offered? || names.empty?

              names.first if names.one?
            end
          end

          def call
            select_profile(Pipeline::ProductRoot.require_pack!)
          rescue Pipeline::Pack::ValidationError, Aethor::Workspace::Binding::InstallationError => error
            context.fail!(error: error.message)
          end

          private

          def select_profile(root)
            explicit = options[:profile]
            return persist(explicit) if explicit

            stored = Pipeline::Pack::ActiveProfile.local_name(root)
            stored ? say_status(:ok, translate(:stored, name: stored), :green) : choose(root)
          end

          def choose(root)
            name = consent.profile(ChoiceSet.for_pack(root))
            return halt if name.empty?

            persist(name)
          end

          def persist(name)
            context.profile = name
            Persist.call!(context)
          end
        end
      end
    end
  end
end
