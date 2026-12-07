# frozen_string_literal: true

require_relative "init_step"
require_relative "../ruby_version"
require_relative "../../../config/runtime_manager"
require_relative "../../../support/process_runner"

module Aethor
  module Workspace
    module Apps
      module InitSteps
        # Runs an arbitrary command list defined by a per-repo init manifest.
        class ShellCommand < InitStep
          class << self
            # @param id [Symbol, String]
            # @param command [Array<String>, String]
            # @return [Class]
            def define(id:, command:)
              Class.new(self).extend(overrides(id.to_sym, Array(command).map(&:to_s)))
            end

            # @param context [Aethor::Workspace::Apps::Context]
            # @return [Symbol]
            def call(context)
              execute(context.path)
            end

            # @param path [String]
            # @return [Symbol]
            def execute(path)
              run(path) ? :ok : :failed
            end

            private

            # @param capability_id [Symbol]
            # @param parts [Array<String>]
            # @return [Module] singleton overrides providing +id+ and +command_parts+
            def overrides(capability_id, parts)
              Module.new do
                define_method(:id) { capability_id }
                define_method(:command_parts) { parts }
              end
            end

            def run(path)
              if Config::RuntimeManager.available?
                Config::RuntimeManager.exec(*command_parts, chdir: path, tools: RubyVersion.tool_specs(path))
              else
                Support::ProcessRunner.call(*command_parts, chdir: path)
              end
            end
          end
        end
      end
    end
  end
end
