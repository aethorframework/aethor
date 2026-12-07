# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/lock/engine"
require_relative "../../../pipeline/lock/errors"
require_relative "../../../pipeline/resolution/errors"

module Aethor
  module Interactors
    module Steps
      module Workspace
        # Regenerates aethor.lock from the active platform profile.
        #
        # +#call+ is the step of +aethor init+ and +aethor doctor --fix+; +.refresh+
        # is the helper used after a profile switch. Both warn on failure: the lock
        # is regenerated deterministically on the next run.
        class Lock < ::Aethor::Interactors::Base
          SCOPE = "interactors.steps.workspace.lock"

          class << self
            # Soft lock refresh after a profile switch (warn on failure).
            # @param host [Base] interactor providing +context+ and +say_status+
            # @return [void]
            def refresh(host)
              return if host.context.failure?

              Pipeline::Lock::Engine.upgrade
              host.say_status(:ok, I18n.t("#{SCOPE}.soft.refreshed"), :green)
            rescue Pipeline::Lock::ValidationError, Pipeline::Resolution::ResolutionError => error
              host.say_status(:warn, I18n.t("#{SCOPE}.soft.failed", message: error.message), :yellow)
            end
          end

          def call
            document = Pipeline::Lock::Engine.upgrade
            say_status(:ok, translate(:refreshed, profile: document.metadata.profile), :green)
          rescue Pipeline::Lock::ValidationError, Pipeline::Resolution::ResolutionError => error
            say_status(:warn, translate("soft.failed", message: error.message), :yellow)
          end
        end
      end
    end
  end
end
