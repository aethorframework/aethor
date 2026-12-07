# frozen_string_literal: true

require_relative "../adapters/hooks"
require_relative "../config/runtime_manager"
require_relative "../workspace/repositories/repository_catalog"

module Aethor
  module Host
    # Silent predicates and the trust step for the runtime manager configs of the workspace.
    #
    # Only a runtime manager that asks configs to be trusted answers the hooks +config_files+, +trust+
    # and +untrusted?+; with any other there is nothing to trust. Operator copy lives on
    # {Presenters::Guidance::RuntimeTrust}.
    class RuntimeTrustGuidance
      class << self
        # True when the workspace runtime manager asks for trust and at least one present catalog
        # checkout has an untrusted config.
        #
        # @return [Boolean]
        def consent_needed?
          untrusted_paths.any?
        end

        # Absolute paths of present catalog repos whose config is untrusted.
        #
        # @return [Array<String>]
        def untrusted_paths
          return [] unless trusting_manager?

          Aethor::Workspace::Repositories::RepositoryCatalog
            .present_entries
            .filter_map { |repo| untrusted_repo_path(repo) }
        end

        # Trusts the config of each path (defaults to {.untrusted_paths}).
        #
        # @param paths [Array<String>]
        # @return [Boolean] true when every trust invocation succeeds
        def trust_paths(paths = untrusted_paths)
          trusting = manager
          return paths.empty? unless Aethor::Adapters::Hooks.answers?(trusting, :trust)

          paths.all? { |path| trusting.trust(chdir: path) }
        end

        # @return [String] the command of the workspace runtime manager
        def tool_name
          manager.command
        end

        # @param path [String]
        # @return [String] what a person runs to trust the config at +path+
        def trust_command(path)
          manager.trust_command(path)
        end

        private

        def manager
          Config::RuntimeManager.adapter
        end

        def trusting_manager?
          Config::RuntimeManager.available? && Aethor::Adapters::Hooks.answers?(manager, :untrusted?)
        end

        def untrusted_repo_path(repo)
          path = repo.absolute_path
          return unless config?(path)
          return unless manager.untrusted?(chdir: path)

          path
        end

        def config?(path)
          Array(Aethor::Adapters::Hooks.call(manager, :config_files))
            .any? { |name| File.file?(File.join(path, name)) }
        end
      end
    end
  end
end
