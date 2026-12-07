# frozen_string_literal: true

require_relative "../../adapters/hooks"
require_relative "../../adapters/registry"

module Aethor
  module Workspace
    module Apps
      # Resolves a Ruby version pin from conventional files in a repository.
      class RubyVersion
        RUBY_VERSION_FILE = ".ruby-version"
        TOOL_VERSIONS_FILE = ".tool-versions"
        # rbenv/rvm style engine prefix in +.ruby-version+ (+ruby-4.0.10+ means +4.0.10+).
        ENGINE_PREFIX = "ruby-"

        class << self
          # @param path [String]
          # @return [Boolean]
          def marked?(path)
            [RUBY_VERSION_FILE, TOOL_VERSIONS_FILE, *runtime_manager_pins].any? do |name|
              File.file?(File.join(path, name))
            end
          end

          # @param path [String]
          # @return [String, nil] bare version string (e.g. +"3.3.0"+)
          def read(path)
            from_ruby_version(path) || from_tool_versions(path)
          end

          # @param path [String]
          # @return [String, nil] runtime manager tool spec (e.g. +"ruby@4.0.5"+)
          def tool_spec(path)
            version = read(path)
            version && "ruby@#{version}"
          end

          # @param path [String]
          # @return [Array<String>]
          def tool_specs(path)
            spec = tool_spec(path)
            spec ? [spec] : []
          end

          private

          # The config file of each runtime manager that pins versions (the first it reads).
          def runtime_manager_pins
            Aethor::Adapters::Registry.all(:runtime_managers).filter_map do |manager|
              Array(Aethor::Adapters::Hooks.call(manager, :config_files)).first
            end
          end

          def from_ruby_version(path)
            file = File.join(path, RUBY_VERSION_FILE)
            return unless File.file?(file)

            value = File.read(file).strip.delete_prefix(ENGINE_PREFIX)
            value.empty? ? nil : value
          end

          def from_tool_versions(path)
            file = File.join(path, TOOL_VERSIONS_FILE)
            return unless File.file?(file)

            match = File.read(file).match(/^ruby\s+(\S+)/)
            match && match[1]
          end
        end
      end
    end
  end
end
