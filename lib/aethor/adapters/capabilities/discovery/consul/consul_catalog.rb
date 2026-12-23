# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

require_relative "../consul"

module Aethor
  module Adapters
    module Capabilities
      module Discovery
        class Consul
          # Read-only Consul HTTP catalog/health for host-side `stack discover`.
          class ConsulCatalog
            STATUS_PRIORITY = %w[critical warning passing].freeze

            # One registered service instance with aggregate check status.
            Entry = Data.define(:service, :instance_id, :address, :port, :status) do
              class << self
                # @param row [Hash] Consul `/v1/health/service/:name` element
                # @return [Entry]
                def from_health_row(row)
                  payload = row.fetch("Service")
                  new(
                    service: payload.fetch("Service"),
                    instance_id: payload.fetch("ID"),
                    address: service_address(payload, row),
                    port: payload.fetch("Port"),
                    status: aggregate_status(row.fetch("Checks", [])),
                  )
                end

                private

                # @param payload [Hash]
                # @param row [Hash]
                # @return [String]
                def service_address(payload, row)
                  address = payload["Address"].to_s
                  return address unless address.empty?

                  row.dig("Node", "Address").to_s
                end

                # @param checks [Array<Hash>]
                # @return [String]
                def aggregate_status(checks)
                  statuses = checks.map { |check| check["Status"].to_s }
                  STATUS_PRIORITY.find { |status| statuses.include?(status) } || "unknown"
                end
              end
            end

            # Raised when Consul HTTP is unreachable or returns a non-success body.
            class UnavailableError < StandardError; end

            OPEN_TIMEOUT = 2
            READ_TIMEOUT = 5
            TIMEOUTS = { open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT }.freeze
            SKIP_SERVICES = %w[consul].freeze

            class << self
              # @param base_url [String]
              # @return [Array<Entry>]
              # @raise [UnavailableError]
              def entries(base_url: Consul.host_http_address)
                new(base_url).entries
              end
            end

            # @param base_url [String]
            def initialize(base_url)
              @base_uri = URI.parse(base_url)
            end

            # @return [Array<Entry>]
            # @raise [UnavailableError]
            def entries
              catalog.keys.sort.reject { |name| SKIP_SERVICES.include?(name) }.flat_map do |name|
                health_entries(name)
              end
            end

            private

            attr_reader :base_uri

            # @return [Hash]
            def catalog
              get_json("/v1/catalog/services")
            end

            # @param name [String]
            # @return [Array<Entry>]
            def health_entries(name)
              get_json("/v1/health/service/#{name}").map { |row| Entry.from_health_row(row) }
            end

            # @param path [String]
            # @return [Object]
            # @raise [UnavailableError]
            def get_json(path)
              JSON.parse(http_get(path))
            rescue UnavailableError
              raise
            rescue StandardError => error
              raise UnavailableError, error.message
            end

            # @param path [String]
            # @return [String] response body of a success response
            # @raise [UnavailableError] on non-success status
            def http_get(path)
              uri = request_uri(path)
              Net::HTTP.start(base_uri.host, base_uri.port, **TIMEOUTS) do |http|
                http.request(Net::HTTP::Get.new(uri)).tap(&:value).body
              end
            rescue Net::HTTPExceptions => error
              raise UnavailableError, "Consul HTTP #{error.response.code}"
            end

            # @param path [String]
            # @return [URI]
            def request_uri(path)
              base_uri.dup.tap { |uri| uri.path = path }
            end
          end
        end
      end
    end
  end
end

module Aethor
  module Adapters
    module Capabilities
      module Discovery
        class Consul
          # Raised when the API of the catalog cannot be read.
          UnavailableError = ConsulCatalog::UnavailableError
        end
      end
    end
  end
end
