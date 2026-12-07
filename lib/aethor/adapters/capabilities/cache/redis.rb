# frozen_string_literal: true

require_relative "../service"

module Aethor
  module Adapters
    module Capabilities
      module Cache
        # Redis: the cache of the stack.
        class Redis < Service
          class << self
            # @return [String]
            def module_name = "redis"
          end
        end
      end
    end
  end
end
