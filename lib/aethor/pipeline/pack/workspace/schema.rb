# frozen_string_literal: true

require_relative "../../../adapters/registry"
require_relative "../../product_root"
require_relative "../paths"

module Aethor
  module Pipeline
    module Pack
      module Workspace
        # Constants defining the workspace configuration contract.
        module Schema
          API_VERSION = "aethorframework.org/v1alpha1"
          KIND = "Workspace"
          DEFAULT_BRANCH = "main"

          # Keys that indicate container or cloud runtime coupling at any nesting level.
          FORBIDDEN_KEYS = [
            *Aethor::Adapters::Registry.ids(:runtime).map(&:to_sym),
            :kubernetes,
            :compose,
            :helm,
            :localstack,
            :containerization,
          ].uniq.freeze

          class << self
            # @return [String]
            # @raise [Pack::ValidationError]
            def config_path
              Pack::Paths.workspace_path(ProductRoot.require_pack!)
            end
          end
        end
      end
    end
  end
end
