# frozen_string_literal: true

require_relative "../../adapters/host/vcs/git"
require_relative "../../support/xdg_home"

module Aethor
  module Workspace
    module Skills
      # Local copy of the skills repository named by +AETHOR_SKILLS_URL+, kept under
      # {Support::XdgHome#data_dir}.
      #
      # {#ensure_present} clones it on first use and fast-forwards it afterwards. {#path}
      # never touches the network.
      class SkillsSource
        URL_ENV = "AETHOR_SKILLS_URL"
        DIRECTORY = "skills"

        # Outcome of {#ensure_present}: +:cloned+, +:updated+, +:stale+ (update failed, the
        # existing copy is used) or +:unavailable+ (no copy and the clone failed).
        Result = Data.define(:status, :path) do
          # @return [Boolean]
          def available? = status != :unavailable
        end

        # @param env [#[]]
        # @param xdg [Support::XdgHome] where the copy lives ({Support::XdgHome#data_dir})
        # @param git [#shallow_clone, #fast_forward]
        def initialize(env: ENV, xdg: Support::XdgHome.new(env:), git: Adapters::Host::Vcs::Git)
          @env = env
          @data_dir = xdg.data_dir
          @git = git
        end

        # @return [String] clone directory (may not exist yet)
        def path
          File.join(@data_dir, DIRECTORY)
        end

        # @return [String] source repository URL or local path, empty while skills are off
        def url
          @env[URL_ENV].to_s.strip
        end

        # Skills are off until the public skills repository is published: only +AETHOR_SKILLS_URL+ turns
        # them on, and nothing clones, links or checks them without it.
        #
        # @return [Boolean]
        def enabled?
          !url.empty?
        end

        # @return [Boolean]
        def present?
          File.directory?(File.join(path, ".git"))
        end

        # Clones the source when no copy exists, otherwise fast-forwards it.
        #
        # @return [Result]
        def ensure_present
          return Result.new(status: update_status, path:) if present?

          Result.new(status: clone_status, path:)
        end

        private

        def update_status
          @git.fast_forward(target_path: path) ? :updated : :stale
        end

        def clone_status
          FileUtils.mkdir_p(@data_dir)
          @git.shallow_clone(remote_url: url, target_path: path) ? :cloned : :unavailable
        end
      end
    end
  end
end
