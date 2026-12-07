# frozen_string_literal: true

require_relative "../product_root"
require_relative "../pack/paths"

module Aethor
  module Pipeline
    module Lock
      # Constants defining the aethor.lock contract.
      module Schema
        API_VERSION = "aethorframework.org/v1alpha1"
        KIND = "AethorLock"

        class << self
          # @return [String]
          # @raise [Pack::ValidationError]
          def path
            Pack::Paths.lock_path(ProductRoot.require_pack!)
          end
        end
      end
    end
  end
end
