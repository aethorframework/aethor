# frozen_string_literal: true

require_relative "../../pack/migration"
require_relative "../../pack/paths"
require_relative "../../product_root"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Notes a pack that still has the +local.yml+ of an earlier release (read for one more minor release), and a
        # pack or host that leaves part of what runs to aethor's packaged defaults: +aethor migrate+ writes them.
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
              return Base.warning(id, I18n.t("#{SCOPE}.legacy"), I18n.t("#{SCOPE}.migrate")) if File.file?(path)

              defaults(Pack::Migration.plan(ProductRoot.current))
            end

            private

            def defaults(plan)
              return Base.ok(id, I18n.t("#{SCOPE}.ok")) unless plan.defaults?

              taken = [
                *plan.workspace.keys.map { |key| "workspace.yml #{key}" },
                *plan.host.keys.map { |key| "host.yml #{key}" },
              ]
              Base.warning(id, I18n.t("#{SCOPE}.defaults", taken: taken.join(", ")), I18n.t("#{SCOPE}.write_defaults"))
            end

            def path
              Pack::Paths.local_configuration_path(ProductRoot.current)
            end
          end
        end
      end
    end
  end
end
