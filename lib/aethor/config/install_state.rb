# frozen_string_literal: true

require_relative "../adapters/registry"
require "fileutils"

require_relative "../support/xdg_home"

module Aethor
  module Config
    # Reads and writes per-user install preferences under {Support::XdgHome#state_dir}.
    module InstallState
      PACKAGE_MANAGER_FILE = "package_manager"

      # The id of the default package manager adapter.
      DEFAULT_PACKAGE_MANAGER = Aethor::Adapters::Registry.ids(:package_managers).first

      class << self
        # @return [String] per-user state directory
        def state_dir
          Support::XdgHome.state_dir
        end

        # @return [String]
        def package_manager_path
          File.join(state_dir, PACKAGE_MANAGER_FILE)
        end

        # @param path [String]
        # @return [String]
        def package_manager(path: package_manager_path)
          read_line(path) || DEFAULT_PACKAGE_MANAGER
        end

        # @param value [String]
        # @param path [String]
        # @return [String]
        def write_package_manager!(value, path: package_manager_path)
          write_line!(path, value)
        end

        # @param path [String]
        # @return [Boolean] whether the package manager file has been written
        def package_manager_configured?(path: package_manager_path)
          File.file?(path)
        end

        private

        # @param path [String]
        # @return [String, nil]
        def read_line(path)
          return unless File.file?(path)

          line = File.read(path).strip
          line unless line.empty?
        end

        # @param target [String]
        # @param line [String]
        # @return [String]
        def write_line!(target, line)
          normalized = line.strip
          FileUtils.mkdir_p(File.dirname(target))
          File.write(target, "#{normalized}\n")
          normalized
        end
      end
    end
  end
end
