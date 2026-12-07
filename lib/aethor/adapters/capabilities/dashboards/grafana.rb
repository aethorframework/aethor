# frozen_string_literal: true

require_relative "../service"

module Aethor
  module Adapters
    module Capabilities
      module Dashboards
        # Grafana: dashboards over the metrics backend, provisioned with it as the default datasource.
        class Grafana < Service
          PROVISIONING_DIR = "grafana/provisioning"
          CONTAINER_PROVISIONING = "/etc/grafana/provisioning"

          class << self
            # @return [String]
            def module_name = "grafana"

            # @return [Integer]
            def port = 3000

            # @return [Boolean]
            def routed? = true

            # @return [Hash{Symbol => String}]
            def credentials
              {
                user: "GF_SECURITY_ADMIN_USER",
                password: "GF_SECURITY_ADMIN_PASSWORD",
              }
            end

            # @return [String] the directory the stage writes, under the observability directory
            def provisioning_dir = PROVISIONING_DIR

            # @param metrics [Class] the metrics adapter; its file name is kept as the datasource file
            # @return [String] the datasource file, under {provisioning_dir}
            def datasource_file(metrics)
              File.join("datasources", "#{metrics.module_name}.yml")
            end

            # @return [String] where the service reads the provisioning directory
            def container_provisioning = CONTAINER_PROVISIONING

            # @param source [Hash] +:name+, +:type+ and +:url+ of the metrics backend
            # @return [Hash] the datasource provisioning document
            def datasource_config(source)
              {
                apiVersion: 1,
                datasources: [
                  {
                    name: source[:name],
                    type: source[:type],
                    access: "proxy",
                    url: source[:url],
                    isDefault: true,
                    editable: false,
                  },
                ],
              }
            end
          end
        end
      end
    end
  end
end
