# frozen_string_literal: true

require "pathname"

require_relative "../../extensions"
require_relative "local_source"
require_relative "paths"
require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      # Filesystem layout of the configurations of a pack in +.aethor/+.
      #
      # +local.yml+ sits next to +workspace.yml+. Each extension kind owns one subdirectory of +.aethor/+.
      # Any other YAML file, outside +state/+, is unsupported by this installation.
      class ConfigurationLayout
        # @param product_root [String]
        def initialize(product_root)
          @product_root = product_root
        end

        # @param kind [Extensions::ConfigurationKind]
        # @return [Array<String>] names of the kind's files (absent directory = none)
        def kind_names(kind)
          yaml_names(Paths.kind_dir(product_root, kind))
        end

        # @return [Array<String>] names of YAML files no installed kind owns
        def unsupported_names
          unowned_files
            .map { |path| path.basename(".yml").to_s }
            .uniq
            .sort
        end

        # @return [Array<String>] human-readable layout violations (empty when valid)
        def errors
          missing_local_errors + Extensions.configuration_kinds.flat_map { |kind| name_errors(kind) }
        end

        private

        attr_reader :product_root

        def unowned_files
          known = known_paths
          Pathname(pack_dir)
            .glob("**/*.yml")
            .select(&:file?)
            .reject { |path| known.intersect?(path.ascend.to_a) }
        end

        # The files and directories of +.aethor/+ that are not unsupported configurations: the workspace,
        # +local.yml+, the variants, the state, the files extensions own, the directories of installed kinds and the
        # retired entries (the loader names those itself).
        def known_paths
          names = [
            Schema::WORKSPACE_FILE,
            Schema::LOCAL_FILE,
            Schema::PROFILES_DIR_NAME,
            Schema::STATE_DIR_NAME,
            *Extensions.pack_file_names,
            *Schema::RETIRED_ENTRIES.keys,
          ]
          names.map { |name| Pathname(pack_dir).join(name) } +
            Extensions.configuration_kinds.map { |kind| Pathname(Paths.kind_dir(product_root, kind)) }
        end

        def pack_dir
          Paths.pack_dir(product_root)
        end

        def missing_local_errors
          path = Paths.local_configuration_path(product_root)
          return [] if File.file?(path) || LocalSource.from_contract?(product_root)

          ["missing configuration file: #{path}"]
        end

        def name_errors(kind)
          kind_names(kind).reject { |name| Schema.extension_name?(name) }.map do |name|
            "invalid configuration name #{name.inspect} in #{Paths.kind_dir(product_root, kind)}/ " \
              "(must match #{Schema::CONFIGURATION_NAME_PATTERN.source} and not be #{Schema::LOCAL_CONFIGURATION.inspect})"
          end
        end

        def yaml_names(directory)
          Pathname(directory).glob("*.yml").select(&:file?).map { |path| path.basename(".yml").to_s }.sort
        end
      end
    end
  end
end
