# frozen_string_literal: true

require_relative "../../config/pack_sources"
require_relative "../../pipeline/runtime/discovery"

module Aethor
  module Workspace
    module Repositories
      # Lists workspace repositories and compose/root path helpers.
      class RepositoryCatalog
        class << self
          def compose_file
            Pipeline::Runtime::Discovery.default_compose_path.to_s
          end

          # @return [Array<Aethor::Config::Entries::Repository>]
          def entries
            Aethor::Config::PackSources.repositories
          end

          # @return [Array<Aethor::Config::Entries::Repository>]
          def missing_entries
            entries.reject { |entry| present?(entry) }
          end

          # @return [Array<Aethor::Config::Entries::Repository>] repos present on disk
          def present_entries
            entries.select { |entry| present?(entry) }
          end

          def missing?
            missing_entries.any?
          end

          # @param repo [Aethor::Config::Entries::Repository]
          # @return [Boolean]
          def present?(repo)
            repo.present?
          end
        end
      end
    end
  end
end
