# frozen_string_literal: true

require_relative "../../product_root"
require_relative "../../pack/configuration_layout"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Reports configuration files that this installation does not support.
        #
        # Detects the files without resolving them. Presence is an error, never silent.
        class UnsupportedConfigurations
          SCOPE = "pipeline.doctor.checks.unsupported_configurations"

          class << self
            # @return [Symbol]
            def id
              :unsupported_configurations
            end

            # @return [Finding]
            def call
              return Base.ok(id, I18n.t("#{SCOPE}.ok_skipped")) unless ProductRoot.pack?

              finding_for_names(Pack::ConfigurationLayout.new(ProductRoot.current).unsupported_names)
            end

            private

            def finding_for_names(names)
              return Base.ok(id, I18n.t("#{SCOPE}.ok_none")) if names.empty?

              Base.error(
                id,
                names.map { |name| I18n.t("pipeline.pack.errors.unsupported_configuration", name:) }.join("; ")
              )
            end
          end
        end
      end
    end
  end
end
