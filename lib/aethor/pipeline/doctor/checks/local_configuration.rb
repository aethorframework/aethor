# frozen_string_literal: true

require_relative "../../pack/errors"
require_relative "../../pack/migration"
require_relative "../../pack/paths"
require_relative "../../product_root"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Refuses a pack that still has the +local.yml+ of an earlier release, and a pack or host that leaves out
        # part of what runs (a +workspace.yml+ without +capabilities+, a choice +host.yml+ does not make): aethor no
        # longer takes it from its packaged defaults, and +aethor migrate+ writes them.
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
              return Base.error(id, Pack::ValidationError.retired_message(:retired_local, path)) if File.file?(path)

              defaults(Pack::Migration.plan(ProductRoot.current))
            rescue Pack::ValidationError => error
              Base.error(id, error.message)
            end

            private

            def defaults(plan)
              return Base.ok(id, I18n.t("#{SCOPE}.ok")) unless plan.defaults?

              taken = [
                *plan.workspace.keys.map { |key| "workspace.yml #{key}" },
                *plan.host.keys.map { |key| "host.yml #{key}" },
              ]
              Base.error(id, I18n.t("#{SCOPE}.defaults", taken: taken.join(", ")), I18n.t("#{SCOPE}.write_defaults"))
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
