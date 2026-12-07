# frozen_string_literal: true

require "fileutils"

require_relative "../../../support/xdg_home"
require_relative "../docker"

module Aethor
  module Adapters
    module Runtime
      class Docker
        # Removes the per-user directories of aethor for implode.
        # Returns status symbols only; callers own user-facing output.
        module ArtifactRemover
          REMOVE_STATUSES = %i[removed missing failed].freeze

          module_function

          # @param xdg [Support::XdgHome]
          # @return [Hash{Symbol => String}] label key => directory, in removal order
          def targets(xdg = Support::XdgHome.new)
            { state: xdg.state_dir, data: xdg.data_dir }
          end

          # @param path [String]
          # @return [Symbol] one of {REMOVE_STATUSES}
          def remove(path)
            return :missing unless File.exist?(path)

            FileUtils.rm_rf(path)
            present_after?(path) ? :failed : :removed
          rescue SystemCallError
            :failed
          end

          # @param path [String]
          # @return [Boolean]
          def present_after?(path)
            File.exist?(path) || File.symlink?(path)
          end
        end
      end
    end
  end
end
