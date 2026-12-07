# frozen_string_literal: true

require "fileutils"
require "forwardable"

require_relative "../../config/vcs"
require_relative "../../pipeline/rendering/schema"
require_relative "../../pipeline/runtime/discovery"
require_relative "repository_catalog"

module Aethor
  module Workspace
    module Repositories
      # Clones, syncs, or removes a single repository via the configured VCS.
      # Returns a status symbol only; callers own user-facing output.
      #
      # Listing helpers live on {RepositoryCatalog}; this class owns per-repo actions.
      class RepositoryInstaller
        STATUSES = [
          :exists,
          :cloned,
          :not_installable,
          :unavailable,
        ].freeze

        SYNC_STATUSES = [
          :synced,
          :missing,
          :not_syncable,
          :unavailable,
        ].freeze

        REMOVE_STATUSES = [
          :removed,
          :missing,
          :failed,
        ].freeze

        COMPOSE_FILENAME = Pipeline::Rendering::Schema::DEFAULT_COMPOSE_FILENAME

        class << self
          extend Forwardable

          # @see RepositoryCatalog
          def_delegators "::Aethor::Workspace::Repositories::RepositoryCatalog",
            :compose_file,
            :entries,
            :missing_entries,
            :present_entries,
            :missing?,
            :present?

          # @param repo [Aethor::Config::Entries::Repository]
          # @return [Symbol] one of {STATUSES}
          def install(repo)
            new(repo).install
          end

          # @param repo [Aethor::Config::Entries::Repository]
          # @return [Symbol] one of {SYNC_STATUSES}
          def sync(repo)
            new(repo).sync
          end

          # @param repo [Aethor::Config::Entries::Repository]
          # @return [Symbol] one of {REMOVE_STATUSES}
          def remove(repo)
            new(repo).remove
          end

          # @return [String] configured VCS name
          def vcs_name
            Aethor::Config::Vcs.name
          end
        end

        # @param repo [Aethor::Config::Entries::Repository]
        def initialize(repo)
          @repo = repo
        end

        # @return [Symbol] +:exists+, +:cloned+, +:not_installable+, or +:unavailable+
        def install
          gate_absent(:exists) do
            return :unavailable unless Config::Vcs.available?

            Config::Vcs.clone(repo) ? :cloned : :not_installable
          end
        end

        # @return [Symbol] +:synced+, +:missing+, +:not_syncable+, or +:unavailable+
        def sync
          gate_present(:missing) do
            return :unavailable unless Config::Vcs.available?

            Config::Vcs.pull(repo) ? :synced : :not_syncable
          end
        end

        # @return [Symbol] +:removed+, +:missing+, or +:failed+
        def remove
          gate_present(:missing) do
            path = repo.absolute_path
            FileUtils.rm_rf(path)
            Dir.exist?(path) ? :failed : :removed
          end
        end

        private

        attr_reader :repo

        def gate_absent(early_status)
          return early_status if repo.present?

          yield
        end

        def gate_present(early_status)
          return early_status unless repo.present?

          yield
        end
      end
    end
  end
end
