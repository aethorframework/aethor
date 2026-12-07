# frozen_string_literal: true

require "fileutils"

require_relative "../config/install_state"

module Aethor
  module Workspace
    # Tracks whether +aethor init+ finished a successful stack bring-up.
    #
    # Persisted at +<state dir>/bootstrapped+ ({Config::InstallState.state_dir}; removed on
    # implode). When marked, a later +aethor init+ skips project
    # initialization so re-runs do not rebuild the stack.
    module BootstrappedMarker
      FILE = "bootstrapped"

      class << self
        # @return [String]
        def path
          File.join(::Aethor::Config::InstallState.state_dir, FILE)
        end

        # @param path [String]
        # @return [Boolean]
        def marked?(path: self.path)
          File.file?(path)
        end

        # @param path [String]
        # @return [void]
        def mark!(path: self.path)
          FileUtils.mkdir_p(File.dirname(path))
          File.write(path, "1\n")
        end

        # @param path [String]
        # @return [void]
        def clear!(path: self.path)
          File.delete(path) if File.file?(path)
        end
      end
    end
  end
end
