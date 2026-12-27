# frozen_string_literal: true

require_relative "../adapters/registry"

require_relative "../support/xdg_home"
require_relative "host_file"

module Aethor
  module Config
    # The package manager the host chose: +package_manager+ of the host's file ({HostFile}). Before the host had that
    # file it was a line in +<state dir>/package_manager+, still read when the file does not say, and copied into the
    # file when +aethor init+ writes it.
    module InstallState
      PACKAGE_MANAGER_FILE = "package_manager"
      KEY = "package_manager"

      # The id of the default package manager adapter.
      DEFAULT_PACKAGE_MANAGER = Aethor::Adapters::Registry.ids(:package_managers).first

      class << self
        # @return [String] per-user state directory
        def state_dir
          Support::XdgHome.state_dir
        end

        # @return [String] the state file of earlier releases
        def package_manager_path
          File.join(state_dir, PACKAGE_MANAGER_FILE)
        end

        # @param host_file [HostFile]
        # @return [String]
        def package_manager(host_file: HostFile.default)
          chosen(host_file) || DEFAULT_PACKAGE_MANAGER
        end

        # @param value [String]
        # @param host_file [HostFile]
        # @return [String]
        def write_package_manager!(value, host_file: HostFile.default)
          host_file.write!(KEY, value.strip)
        end

        # @param host_file [HostFile]
        # @return [Boolean] whether the host chose one
        def package_manager_configured?(host_file: HostFile.default)
          chosen(host_file).is_a?(String)
        end

        # @param path [String] the state file of earlier releases
        # @return [String, nil] what it holds, for the host's file to take once
        def legacy_package_manager(path: package_manager_path)
          return unless File.file?(path)

          line = File.read(path).strip
          line unless line.empty?
        end

        private

        def chosen(host_file)
          host_file.value(KEY) || legacy_package_manager
        end
      end
    end
  end
end
