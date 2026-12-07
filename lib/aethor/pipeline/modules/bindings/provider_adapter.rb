# frozen_string_literal: true

module Aethor
  module Pipeline
    module Modules
      module Bindings
        # Contract for managed capability provider plugins (`provider:` leaves).
        class ProviderAdapter
          class << self
            # @return [Symbol]
            def provider_id
              raise NotImplementedError
            end

            # @param _capability [Pack::Resolved::Capability]
            # @return [void]
            # @raise [AdapterError]
            def validate(*)
              raise NotImplementedError
            end
          end
        end
      end
    end
  end
end
