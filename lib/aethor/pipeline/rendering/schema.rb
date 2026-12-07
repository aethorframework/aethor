# frozen_string_literal: true

require_relative "../product_root"
require_relative "../pack/paths"

module Aethor
  module Pipeline
    module Rendering
      # Constants for the renderer framework.
      module Schema
        RENDERER_DOCKER_COMPOSE = :docker_compose

        DEFAULT_COMPOSE_FILENAME = "platform.compose.yml"
        COMPOSE_TEMPLATE = File.expand_path("templates/platform.compose.yml.erb", __dir__)

        # Compose defaults shared by renderers.
        module ComposeDefaults
          # Stable Compose network key; Docker network +name:+ comes from workspace namespace.
          NETWORK_KEY = "platform"
          RESTART_POLICY = "unless-stopped"
        end

        include ComposeDefaults

        class << self
          # @return [String]
          # @raise [Pack::ValidationError]
          def output_dir
            Pack::Paths.render_dir(ProductRoot.require_pack!)
          end
        end
      end
    end
  end
end
