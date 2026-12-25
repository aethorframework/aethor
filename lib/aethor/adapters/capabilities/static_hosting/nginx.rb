# frozen_string_literal: true

module Aethor
  module Adapters
    module Capabilities
      module StaticHosting
        # nginx: serves each static site an extension offers from its own container, its directory mounted read-only.
        class Nginx
          class << self
            # @return [String]
            def static_hosting_id = "nginx"

            # @return [String] the image of each site's service
            def image = "nginx:alpine"

            # @return [String] where the site's directory is mounted in the container
            def document_root = "/usr/share/nginx/html"

            # @return [Integer] the port the ingress sends the site's host to
            def port = 80
          end
        end
      end
    end
  end
end
