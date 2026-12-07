# frozen_string_literal: true

require_relative "../pack/schema"

module Aethor
  module Pipeline
    module Reconcile
      # Discriminates the +local+ configuration from every other configuration name.
      #
      # Targets of other configurations are built by the target class of an extension kind
      # (see {Target.build}).
      module ExecutionMode
        module_function

        # @param configuration [String, Symbol]
        # @return [Boolean]
        def local?(configuration)
          configuration.to_s.strip == Pack::Schema::LOCAL_CONFIGURATION
        end
      end
    end
  end
end
