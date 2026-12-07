# frozen_string_literal: true

require "cgi"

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

          module_function

          # @param host [String] hostname the module is published under
          # @param port [Integer] host port
          # @param credentials [#user, #password, nil]
          # @return [Array<Field>] host, port, maintenance database, username and password; a value
          #   that is not known is left out
          def fields(host:, port:, credentials:)
            values = {
              host:,
              port:,
              database: Schema::DATABASE_MAINTENANCE_DB,
              username: credentials&.user,
              password: credentials&.password,
            }
            values.filter_map { |key, value| field(key, value) }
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
