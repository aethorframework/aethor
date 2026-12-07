# frozen_string_literal: true

require "open3"
require_relative "../../../support/process_runner"

module Aethor
  module Adapters
    module Host
      module Vcs
        # Git VCS adapter.
        # Light adapter contract (operations only): clone, pull, shallow clone, fast-forward.
        class Git
          class << self
            # @return [String]
            def command
              "git"
            end

            # @return [Boolean]
            def available?
              Aethor::Support::CommandCheck.new("git").passes?
            end

            # @param branch [String]
            # @param remote_url [String]
            # @param target_path [String]
            # @return [Boolean]
            def clone(branch:, remote_url:, target_path:)
              _stdout, _stderr, status = Open3.capture3(
                command, "clone", "-b", branch, remote_url, target_path,
              )
              status.success?
            end

            # Clones only the latest commit of the default branch, quietly.
            #
            # @param remote_url [String] URL or local path
            # @param target_path [String]
            # @return [Boolean]
            def shallow_clone(remote_url:, target_path:)
              _stdout, _stderr, status = Open3.capture3(command, "clone", "--depth", "1", remote_url, target_path)
              status.success?
            end

            # Fast-forwards an existing clone from its upstream, quietly.
            #
            # @param target_path [String]
            # @return [Boolean]
            def fast_forward(target_path:)
              _stdout, _stderr, status = Open3.capture3(command, "pull", "--ff-only", chdir: target_path)
              status.success?
            end

            # Fetch, fast-forward pull, and refresh submodules in an existing clone.
            #
            # @param target_path [String]
            # @return [Boolean]
            def pull(target_path:)
              fetch(target_path) &&
                fast_forward_pull(target_path) &&
                update_submodules(target_path)
            end

            private

            def fetch(target_path)
              Support::ProcessRunner.call(command, "fetch", "--prune", chdir: target_path)
            end

            def fast_forward_pull(target_path)
              Support::ProcessRunner.call(command, "pull", "--ff-only", chdir: target_path)
            end

            def update_submodules(target_path)
              Support::ProcessRunner.call(
                command, "submodule", "update", "--init", "--recursive", chdir: target_path,
              )
            end
          end
        end
      end
    end
  end
end
