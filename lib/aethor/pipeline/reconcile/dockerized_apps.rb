# frozen_string_literal: true

require_relative "../pack/errors"
require_relative "../pack/paths"
require_relative "../pack/skipped_services"
require_relative "../../workspace/apps/service_manifest"
require_relative "../pack/workspace/errors"
require_relative "../pack/workspace/parser"

module Aethor
  module Pipeline
    module Reconcile
      # Discovers workspace app aliases that have a local Dockerfile.dev (compose services).
      module DockerizedApps
        module_function

        # @param product_root [String]
        # @return [Array<String>]
        def aliases(product_root)
          load_aliases(product_root).select { |name| dockerized?(product_root, name) }.sort
        rescue Pack::ValidationError, Pack::Workspace::ValidationError
          []
        end

        # @param product_root [String]
        # @param alias_name [String]
        # @return [Boolean]
        def dockerized?(product_root, alias_name)
          candidate_roots(product_root, alias_name).any? do |root|
            dockerfile = Workspace::Apps::ServiceManifest.read(root).settings.dockerfile
            File.file?(File.join(root, dockerfile))
          end
        end

        # @param product_root [String]
        # @param alias_name [String]
        # @return [Array<String>]
        def candidate_roots(product_root, alias_name)
          [
            File.join(product_root, alias_name),
            File.expand_path(File.join(product_root, "..", alias_name)),
          ]
        end

        def load_aliases(product_root)
          Pack::Workspace::Parser.load(Pack::Paths.workspace_path(product_root))
            .without(Pack::SkippedServices.names(product_root))
            .repositories
            .map { |repo| repo.repo_alias.to_s }
        end
        module_function :load_aliases
      end
    end
  end
end
