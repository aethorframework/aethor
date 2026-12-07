# frozen_string_literal: true

require_relative "../../base"
require_relative "package_versions"
require_relative "versions"

module Aethor
  module Interactors
    module Steps
      module SelfUpdate
        # A Bundler installation is never changed: print the +bundle update+ command instead.
        class Bundler < ::Aethor::Interactors::Base
          include Versions

          SCOPE = "interactors.commands.root.self_update"

          def call
            outdated = context.check ? version_rows.select(&:outdated?) : []
            say_status(
              :bundler,
              translate(:bundler, command: Interactors::Steps::SelfUpdate::PackageVersions.bundle_update_command),
              :cyan,
            )
            fail_update_available unless outdated.empty?
          end
        end
      end
    end
  end
end
