# frozen_string_literal: true

require_relative "../../pipeline/pack/schema"

module Aethor
  module Cli
    module Concerns
      # Runs reconcile CLI verbs for the local configuration.
      #
      # Included inside command +no_commands+ so helpers are not Thor verbs.
      module ReconcileMode
        LOCAL_CONFIG = Pipeline::Pack::Schema::LOCAL_CONFIGURATION

        private

        # @param interactor_class [Class]
        # @return [void]
        def run_local_reconcile(interactor_class)
          run_interactor(interactor_class, **local_reconcile_context)
        end

        # @return [Hash] the reconcile target of the local configuration, for a verb that reconciles
        def local_reconcile_context
          { configuration: LOCAL_CONFIG, profile: options[:profile], instance: nil }
        end
      end
    end
  end
end
