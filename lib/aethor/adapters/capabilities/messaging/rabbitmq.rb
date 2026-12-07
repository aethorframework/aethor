# frozen_string_literal: true

require_relative "../service"

module Aethor
  module Adapters
    module Capabilities
      module Messaging
        # RabbitMQ: the message broker of the stack.
        class Rabbitmq < Service
          class << self
            # @return [String]
            def module_name = "rabbitmq"

            # @return [String]
            def display_name = "RabbitMQ"

            # @return [Hash{Symbol => String}]
            def credentials
              {
                user: "RABBITMQ_DEFAULT_USER",
                password: "RABBITMQ_DEFAULT_PASS",
              }
            end
          end
        end
      end
    end
  end
end
