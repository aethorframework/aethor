# frozen_string_literal: true

require_relative "init_step"
require_relative "../ruby_version"
require_relative "../../../config/runtime_manager"
require_relative "../../../config/package_manager"

module Aethor
  module Workspace
    module Apps
      module InitSteps
        # Installs the project Ruby runtime via workspace runtime manager, with package-manager fallback.
        class Runtime < InitStep
          class << self
            # @return [Symbol]
            def id
              :runtime
            end

            # @param path [String]
            # @param repo [Object, nil]
            # @return [Boolean]
            def applicable?(path, **)
              RubyVersion.marked?(path)
            end

            # @param context [Aethor::Workspace::Apps::Context]
            # @return [Symbol]
            def call(context)
              path = context.path
              return install_with_workspace_runtime(path) if Config::RuntimeManager.available?
              return install_with_package_manager(path) if Config::PackageManager.available?

              :unavailable
            end

            private

            def install_with_workspace_runtime(path)
              spec = RubyVersion.tool_spec(path)
              return Config::RuntimeManager.install(chdir: path) ? :ok : :failed unless spec

              Config::RuntimeManager.install(spec, chdir: path) ? :ok : :failed
            end

            def install_with_package_manager(path)
              version = RubyVersion.read(path)
              return :skipped unless version

              Config::PackageManager.install("ruby@#{version}") ? :ok : :failed
            end
          end
        end
      end
    end
  end
end
