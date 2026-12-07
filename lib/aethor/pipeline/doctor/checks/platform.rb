# frozen_string_literal: true

require_relative "../../product_root"
require_relative "../../pack/loader"
require_relative "../../pack/errors"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Validates the product pack workspace / stage / workstation YAML.
        class Platform
          SCOPE = "pipeline.doctor.checks.platform"

          class << self
            # @return [Symbol]
            def id
              :platform
            end

            # @return [Finding]
            def call
              ::Aethor::Pipeline::Pack::Loader.load(ProductRoot.current)
              Base.ok(id, I18n.t("#{SCOPE}.ok_pack"))
            rescue ::Aethor::Pipeline::Pack::ValidationError => error
              Base.error(id, error.message, I18n.t("#{SCOPE}.resolution_pack"))
            end
          end
        end
      end
    end
  end
end
