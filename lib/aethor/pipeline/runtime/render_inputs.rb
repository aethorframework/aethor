# frozen_string_literal: true

require "digest"
require "json"
require "pathname"
require_relative "../../config/host_file"
require_relative "../../extensions/discovery"
require_relative "../../version"
require_relative "../../workspace/apps/service_manifest"
require_relative "../../workspace/repositories/repository_catalog"
require_relative "../pack/paths"
require_relative "../pack/variants"
require_relative "../product_root"

module Aethor
  module Pipeline
    module Runtime
      # What a render of the stack is made from, as a digest of each input, written beside the Compose file the render
      # wrote ({FILE}) and compared with the inputs now: a render is behind when one of them moved since. The inputs
      # are +workspace.yml+, the profile this machine selected and every variant, the +aethor.yml+ of each service,
      # +aethor.lock+, +host.yml+, and the versions of aethor and of each extension loaded (a new gem changes the
      # templates and the modules with the same files).
      module RenderInputs
        # The digest of an input that is not there.
        ABSENT = "absent"
        FILE = "render-inputs.json"
        GEMS = "gems"

        module_function

        # A record that cannot be written leaves the render without one, which is not said to be behind: it never
        # fails the render.
        #
        # @param artifact_path [String, Pathname] the Compose file a render wrote
        # @param product_root [String]
        # @return [void]
        def record(artifact_path, product_root = ProductRoot.current.to_s)
          record_path(artifact_path).write(JSON.pretty_generate(current(product_root)))
        rescue StandardError
          nil
        end

        # @param artifact_path [String, Pathname]
        # @param product_root [String]
        # @return [Array<String>] the inputs that moved since the render, by their name; none without a record (a
        #   render of an earlier aethor, which is not said to be behind)
        def changed(artifact_path, product_root = ProductRoot.current.to_s)
          recorded = read(artifact_path)
          return [] unless recorded

          now = current(product_root)
          (recorded.keys | now.keys).reject { |name| recorded[name] == now[name] }.sort
        end

        # @param product_root [String]
        # @return [Hash{String => String}] the digest of each input, by its name
        def current(product_root)
          files(product_root).transform_values { |path| digest(path) }.merge(GEMS => gems)
        end

        # @return [Hash{String => String}] the files of the inputs, by the name a person reads
        def files(product_root)
          root = Pathname(product_root)
          pack = [
            Pack::Paths.workspace_path(product_root),
            Pack::Paths.active_profile_path(product_root),
            *Pack::Variants.files(product_root),
            Pack::Paths.lock_path(product_root),
          ]
          named = pack.to_h { |path| [Pathname(path).relative_path_from(root).to_s, path.to_s] }
          named.merge(manifests).merge(Config::HostFile::FILE => Config::HostFile.default.path.to_s)
        end

        # @return [Hash{String => String}] the +aethor.yml+ of each service, by +<service>/aethor.yml+
        def manifests
          file = Workspace::Apps::ServiceManifest::FILE
          Workspace::Repositories::RepositoryCatalog.entries.to_h do |entry|
            ["#{entry.name}/#{file}", File.join(entry.absolute_path.to_s, file)]
          end
        end

        # @return [String] aethor's version and those of the extensions loaded
        def gems
          extensions = Gem.loaded_specs.values.select { |spec| Extensions::Discovery.declared_path(spec) }
          ["aethor #{VERSION}", *extensions.map { |spec| "#{spec.name} #{spec.version}" }.sort].join(", ")
        end

        def digest(path) = File.file?(path) ? Digest::SHA256.file(path).hexdigest : ABSENT

        def record_path(artifact_path) = Pathname(artifact_path).dirname.join(FILE)

        # @return [Hash{String => String}, nil] the record of the render; nil without one
        def read(artifact_path)
          path = record_path(artifact_path)
          JSON.parse(path.read) if path.file?
        rescue JSON::ParserError
          nil
        end
      end
    end
  end
end
