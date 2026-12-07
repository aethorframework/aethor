# frozen_string_literal: true

require_relative "../service"

module Aethor
  module Adapters
    module Capabilities
      module Mail
        # Mailpit: catches the mail the apps send, with its inbox behind the ingress.
        class Mailpit < Service
          class << self
            # @return [String]
            def module_name = "mailpit"

            # @return [Integer]
            def port = 8025

            # @return [Boolean]
            def routed? = true
          end
        end
      end
    end
  end
end
