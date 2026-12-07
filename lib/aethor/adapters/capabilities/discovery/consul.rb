# frozen_string_literal: true

require "uri"

require_relative "../service"

module Aethor
  module Adapters
    module Capabilities
      module Discovery
        # Consul: the service catalog apps register with, and the health of each instance.
        class Consul < Service
          # The address apps use inside the stack.
          HTTP_ADDRESS = "http://consul:8500"
          # Compose publishes the API on 127.0.0.1:8500 only; the host-side CLI reads it there.
          HOST_HTTP_ADDRESS = "http://127.0.0.1:8500"

          class << self
            # @return [String]
            def module_name = "consul"

            # @return [String]
            def http_address = HTTP_ADDRESS

            # @return [String]
            def host_http_address = HOST_HTTP_ADDRESS

            # @return [String] +host:port+ of {host_http_address}
            def host_address = URI(host_http_address).then { |uri| "#{uri.host}:#{uri.port}" }

            # @return [Array<ConsulCatalog::Entry>] the registered instances, read from the host
            # @raise [UnavailableError] when the API cannot be read
            def entries
              ConsulCatalog.entries
            end

            # @return [Hash{String => String}] the environment that points an app at the catalog
            def app_environment
              { "CONSUL_HTTP_ADDR" => http_address }
            end
          end
        end
      end
    end
  end
end

require_relative "consul/consul_catalog"
