# frozen_string_literal: true

require_relative "../service"

module Aethor
  module Adapters
    module Capabilities
      module TracingBackend
        # Jaeger: stores the traces the collector forwards and shows them.
        class Jaeger < Service
          class << self
            # @return [String]
            def module_name = "jaeger"

            # @return [Integer] its UI
            def port = 16_686
          end
        end
      end
    end
  end
end
