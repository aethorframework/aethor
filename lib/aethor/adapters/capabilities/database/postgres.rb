# frozen_string_literal: true

require_relative "../service"

module Aethor
  module Adapters
    module Capabilities
      module Database
        # PostgreSQL: the database of the workspace apps.
        class Postgres < Service
          PORT = 5432
          # Published on the host so local tools can connect.
          HOST_PORT = 5433
          MAINTENANCE_DATABASE = "postgres"

          class << self
            # @return [String]
            def module_name = "postgres"

            # @return [String]
            def display_name = "PostgreSQL"

            # @return [Integer]
            def port = PORT

            # @return [Integer]
            def host_port = HOST_PORT

            # @return [String] the database that always exists, for tools that connect before an app
            def maintenance_database = MAINTENANCE_DATABASE

            # @return [Hash{Symbol => String}]
            def credentials
              {
                user: "POSTGRES_USER",
                password: "POSTGRES_PASSWORD",
              }
            end

            # @param user [String]
            # @return [Array<String>]
            def healthcheck_test(user)
              ["CMD-SHELL", "pg_isready -U #{user}"]
            end

            # @param user [String]
            # @param password [String]
            # @param database [String]
            # @return [String] the URL an app connects with, inside the stack
            def url(user:, password:, database:)
              "postgres://#{user}:#{password}@#{module_name}:#{port}/#{database}"
            end
          end
        end
      end
    end
  end
end
