# frozen_string_literal: true

require_relative "init_step"
require_relative "../../../adapters/registry"

module Aethor
  module Workspace
    module Apps
      module InitSteps
        # Installs git hooks with the hook manager whose config file the checkout has.
        class Hooks < InitStep
          class << self
            # @return [Symbol]
            def id
              :hooks
            end

            # @param path [String]
            # @param repo [Object, nil]
            # @return [Boolean]
            def applicable?(path, **)
              managers.any? { |manager| marked?(manager, path) }
            end

            # @param context [Aethor::Workspace::Apps::Context]
            # @return [Symbol]
            def call(context)
              path = context.path
              manager = manager_for(path)
              return :skipped unless manager

              install_hooks(manager, path)
            end

            private

            def install_hooks(manager, path)
              return :unavailable unless manager.available?

              manager.install(chdir: path) ? :ok : :failed
            end

            def managers
              Aethor::Adapters::Registry.all(:hook_managers)
            end

            def manager_for(path)
              managers.find { |manager| marked?(manager, path) }
            end

            def marked?(manager, path)
              manager.config_files.any? { |filename| File.file?(File.join(path, filename)) }
            end
          end
        end
      end
    end
  end
end
