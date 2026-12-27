# frozen_string_literal: true

require "cgi"

require_relative "../../../extensions"
require_relative "schema"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # Connection settings the portal lists, one copyable field each, for a capability a browser
        # cannot open. The fields follow the form a database client such as pgAdmin shows.
        module PortalConnection
          SCOPE = "pipeline.rendering.workspace_apps.portal_connection"

          # One labelled value, both escaped for HTML.
          Field = Data.define(:label, :value)
          # What an extension may say reaches a capability from the host, in this order.
          ENDPOINT_FIELDS = %i[host port ssl_mode command].freeze

          module_function

          # @param host [String] hostname the module is published under
          # @param port [Integer] host port
          # @param credentials [#user, #password, nil]
          # @return [Array<Field>] host, port, maintenance database, username and password; a value
          #   that is not known is left out
          # @param endpoint [Hash{Symbol => Object}] how it is reached ({.endpoint})
          # @param credentials [#user, #password, nil]
          # @return [Array<Field>]
          def fields(endpoint:, credentials:)
            values = {
              **endpoint,
              database: Schema::Database.maintenance_database,
              username: credentials&.user,
              password: credentials&.password,
            }
            values.filter_map { |key, value| field(key, value) }
          end

          # @param name [String] the capability's module
          # @param host [String]
          # @param port [Integer, nil] the host port, nil while the stack publishes none
          # @return [Hash{Symbol => Object}] the host and its port; with no port, the fields an extension says reach it
          #   from the host (+extension.host_access+), in their place
          def endpoint_for(name, host, port)
            reached = Aethor::Extensions.host_access_endpoint(name) unless port
            reached ? reached.slice(*ENDPOINT_FIELDS) : { host:, port: }
          end

          # @param key [Symbol]
          # @param value [Object, nil]
          # @return [Field, nil]
          def field(key, value)
            text = value.to_s
            return if text.empty?

            Field.new(label: CGI.escapeHTML(I18n.t("#{SCOPE}.#{key}")), value: CGI.escapeHTML(text))
          end
        end
      end
    end
  end
end
