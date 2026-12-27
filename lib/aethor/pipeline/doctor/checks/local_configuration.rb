# frozen_string_literal: true

require_relative "../../pack/paths"
require_relative "../../product_root"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Notes a pack that still has the +local.yml+ of an earlier release: it is read for one more minor release,
        # and +aethor migrate+ moves what it holds where it now goes.
        class LocalConfiguration
          SCOPE = "pipeline.doctor.checks.local_configuration"

          class << self
            # @return [Symbol]
            def id
              :local_configuration
            end

            # @return [Finding]
            def call
              return Base.ok(id, I18n.t("#{SCOPE}.ok_skipped")) unless ProductRoot.pack?
              return Base.ok(id, I18n.t("#{SCOPE}.ok")) unless File.file?(path)

              Base.warning(id, I18n.t("#{SCOPE}.legacy"), I18n.t("#{SCOPE}.migrate"))
            end

            private

            def path
              Pack::Paths.local_configuration_path(ProductRoot.current)
            end
          end
        end
      end
    end
  end
end
