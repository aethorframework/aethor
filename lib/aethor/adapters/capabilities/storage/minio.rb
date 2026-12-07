# frozen_string_literal: true

require_relative "../service"

module Aethor
  module Adapters
    module Capabilities
      module Storage
        # MinIO: S3-compatible object storage, with its console behind the ingress.
        class Minio < Service
          class << self
            # @return [String]
            def module_name = "minio"

            # @return [String]
            def display_name = "MinIO"

            # @return [Integer]
            def port = 9000

            # @return [Boolean]
            def routed? = true

            # @return [Hash{Symbol => String}]
            def credentials
              {
                user: "MINIO_ROOT_USER",
                password: "MINIO_ROOT_PASSWORD",
              }
            end
          end
        end
      end
    end
  end
end
