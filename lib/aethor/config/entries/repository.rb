# frozen_string_literal: true

require_relative "../../pipeline/product_root"
require_relative "../../workspace/apps/service_manifest"
require_relative "discovery_registration"

module Aethor
  module Config
    module Entries
      # Represents a repository entry from workspace configuration.
      #
      # A service is cloned into +<product root>/<alias>+. The product root defaults to the
      # active one and can be given with +:root+.
      class Repository
        # How the service is named and described: what +workspace.yml+ declares for it, else what its own
        # +aethor.yml+ says (+metadata.displayName+, +metadata.description+), else its alias for the name.
        module Describable
          # @return [Presentation] how the apps portal shows the service
          def presentation
            values = identity
            Presentation.new(display_name: values[:display_name] || name, description: values[:description])
          end

          # @return [Hash{Symbol => String}] the +display_name+ and +description+ of the service (the ones
          #   neither file gives are absent)
          def identity
            own = service_identity
            {
              display_name: @entry[:display_name] || own.display_name,
              description: @entry[:description] || own.description,
            }.compact
          end

          # @return [Aethor::Workspace::Apps::ServiceManifest::Identity] the +metadata+ of the service's +aethor.yml+
          #   (all nil without a valid file)
          def service_identity
            @_service_identity ||= ::Aethor::Workspace::Apps::ServiceManifest.read(absolute_path).settings.identity
          end
        end

        include Describable

        # scp-like SSH: git@host:org/repo(.git)
        SCP_LIKE_REMOTE = /\A(?<user>[^@]+)@(?<host>[^:]+):(?<path>.+?)(?:\.git)?\z/

        def initialize(entry)
          @entry = entry
          @discovery_register = DiscoveryRegistration.enabled?(entry)
        end

        # @return [String]
        def remote
          @entry[:remote]
        end

        def name
          @entry[:alias] || slug
        end

        def branch
          @entry[:branch] || "main"
        end

        def slug
          @_slug ||= self.class.slug_from_remote(remote)
        end

        # @return [String] +<product root>/<alias>+
        def absolute_path
          @_absolute_path ||= File.expand_path(
            File.join(@entry[:root] || Pipeline::ProductRoot.current, directory_name)
          )
        end

        # @return [String] directory name inside the product root
        def directory_name
          @entry[:alias] || File.basename(slug)
        end

        # @return [String] scp-like SSH URL for cloning (normalized with .git)
        def remote_url
          @_remote_url ||= self.class.normalize_remote(remote)
        end

        # @return [Boolean] whether the repository directory exists locally
        def present?
          Dir.exist?(absolute_path)
        end

        # Whether the app should self-register with the discovery service when discovery is active.
        # @return [Boolean]
        def discovery_register?
          @discovery_register
        end

        # Portal label of a service (its key when no display name is set) and optional summary.
        Presentation = Data.define(:display_name, :description)

        # Parsed scp-like remote: user, host, namespace (first path segment), full org/repo path.
        RemoteParts = Data.define(:user, :host, :namespace, :path)

        class << self
          # @param remote [String]
          # @return [Boolean]
          def valid_remote?(remote)
            remote.to_s.match?(SCP_LIKE_REMOTE)
          end

          # @param remote [String]
          # @return [RemoteParts, nil]
          def parse_remote(remote)
            return unless valid_remote?(remote)

            match = remote.match(SCP_LIKE_REMOTE)
            path = slug_from_remote(remote)
            RemoteParts.new(user: match[:user], host: match[:host], namespace: path.split("/", 2).first, path:)
          end

          # @param remote [String]
          # @return [String] org/repo path without .git
          def slug_from_remote(remote)
            match = remote.match(SCP_LIKE_REMOTE) or raise ArgumentError, "unsupported repository remote: #{remote}"
            match[:path]
          end

          # @param remote [String]
          # @return [String]
          def normalize_remote(remote)
            match = remote.match(SCP_LIKE_REMOTE) or raise ArgumentError, "unsupported repository remote: #{remote}"
            path = match[:path].delete_suffix(".git")
            "#{match[:user]}@#{match[:host]}:#{path}.git"
          end
        end
      end
    end
  end
end
