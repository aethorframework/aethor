# frozen_string_literal: true

require_relative "../adapters/registry"
require_relative "host_file"

module Aethor
  module Config
    # Resolves the VCS adapter the host chose (+vcs+ of the host's file, +git+ when it does not say) and delegates
    # clone/pull operations.
    #
    # Public methods on this facade (other than {.name} / {.adapter}) define the
    # adapter contract, which {Adapters::Registry} checks.
    module Vcs
      DEFAULT_ADAPTER = "git"
      KEY = "vcs"

      class << self
        # @return [String] configured VCS name (e.g. "git")
        def name
          HostFile.default.value(KEY) || DEFAULT_ADAPTER
        end

        # @return [Class] the VCS adapter
        def adapter
          load_adapter_class
        end

        # @return [Boolean]
        def available?
          adapter.available?
        end

        # @param repo [Aethor::Config::Entries::Repository]
        # @return [Boolean]
        def clone(repo)
          adapter.clone(
            branch: repo.branch,
            remote_url: repo.remote_url,
            target_path: repo.absolute_path,
          )
        end

        # @param repo [Aethor::Config::Entries::Repository]
        # @return [Boolean]
        def pull(repo)
          adapter.pull(target_path: repo.absolute_path)
        end

        private

        def load_adapter_class
          vcs_name = name
          Adapters::Registry.find(:vcs, vcs_name) || raise(KeyError, "VCS adapter not found: #{vcs_name}")
        end
      end
    end
  end
end
