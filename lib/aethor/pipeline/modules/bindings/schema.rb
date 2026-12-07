# frozen_string_literal: true

module Aethor
  module Pipeline
    module Modules
      module Bindings
        # Constants for binding adapter plugins.
        module Schema
          SCOPE = "pipeline.modules.bindings.schema"
          SUPPORTED_SIZING_KEYS = %i[memory cpu].freeze
        end
      end
    end
  end
end
