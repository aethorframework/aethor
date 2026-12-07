# frozen_string_literal: true

require_relative "init_step"
require_relative "../ruby_version"
require_relative "../../../config/runtime_manager"
require_relative "../../../support/process_runner"

module Aethor
  module Workspace
    module Apps
      module InitSteps
        # Installs Ruby gem dependencies with Bundler for development.
        class Bundler < InitStep
          class << self
            # @return [Symbol]
            def id
              :bundler
            end

            # @param path [String]
            # @param repo [Object, nil]
            # @return [Boolean]
            def applicable?(path, **)
              File.file?(File.join(path, "Gemfile"))
            end

            # @param context [Aethor::Workspace::Apps::Context]
            # @return [Symbol]
            def call(context)
              bundle_install(context.path) ? :ok : :failed
            end

            private

            def bundle_install(path)
              if Config::RuntimeManager.available?
                Config::RuntimeManager.exec("bundle", "install", chdir: path, tools: RubyVersion.tool_specs(path))
              else
                Support::ProcessRunner.call("bundle", "install", chdir: path)
              end
            end
          end
        end
      end
    end
  end
end
