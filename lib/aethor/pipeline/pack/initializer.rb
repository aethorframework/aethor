# frozen_string_literal: true

require "fileutils"

require_relative "../../support/yaml_writer"
require_relative "../../workspace/binding/installation_binding"
require_relative "../../workspace/binding/installation_errors"
require_relative "errors"
require_relative "paths"
require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      # Seeds a product-root `.aethor/` directory with the example of `examples/workspace-pack/` (its `workspace.yml`
      # and its variants), the workspace named after the product root's directory ({.workspace_name}): its
      # `metadata.name`, `metadata.displayName` and `network.domain` (`<name>.localhost`).
      #
      # Cross-ProductRoot installation binding is delegated to {Aethor::Workspace::Binding::InstallationBinding}
      # (bind only after successful seed).
      class Initializer
        # The example's files besides +workspace.yml+ (its variants): a seed writes them, {.eject} those a pack lacks.
        DEFAULT_FILES = [File.join(Schema::PROFILES_DIR_NAME, "minimal.yml")].freeze
        # The name of a workspace whose directory's name has no letter or digit.
        FALLBACK_NAME = "workspace"
        MODE_CREATE = :create
        MODE_REPLACE = :replace

        class << self
          # @param product_root [String]
          # @param mode [Symbol] +MODE_CREATE+ or +MODE_REPLACE+
          # @param binding [Symbol] +:keep+, or +:move+ to move the installation binding to
          #   +product_root+ after the seed
          # @return [String] pack directory path
          # @raise [ValidationError]
          # @raise [Community::InstallationError]
          def call(product_root, mode: MODE_CREATE, binding: :keep)
            new(product_root, mode:, binding:).call
          end

          # @return [String]
          def example_root
            Paths.example_root
          end

          # @param product_root [String]
          # @return [String] the directory's name as a workspace's (a Compose project's and a DNS label's): lowercase
          #   letters, digits and hyphens
          def workspace_name(product_root)
            name = File.basename(product_root).downcase.gsub(/[^a-z0-9]+/, "-").gsub(/\A-+|-+\z/, "")
            name.empty? ? FALLBACK_NAME : name
          end

          # Writes the example's variants the pack lacks, so they can be edited. It never overwrites a file.
          #
          # @param product_root [String]
          # @return [Array<String>] the paths written, relative to +.aethor/+
          def eject(product_root)
            pack = Paths.pack_dir(product_root)
            DEFAULT_FILES
              .reject { |relative| File.exist?(File.join(pack, relative)) }
              .each { |relative| copy_default(relative, pack) }
          end

          private

          def copy_default(relative, pack)
            target = File.join(pack, relative)
            FileUtils.mkdir_p(File.dirname(target))
            FileUtils.cp(File.join(example_root, relative), target)
          end
        end

        # @param product_root [String]
        # @param mode [Symbol]
        # @param binding [Symbol] +:keep+ or +:move+
        def initialize(product_root, mode: MODE_CREATE, binding: :keep)
          @product_root = File.expand_path(product_root)
          @mode = mode
          @binding = binding
        end

        # @return [String]
        # @raise [ValidationError]
        # @raise [Community::InstallationError]
        def call
          ensure_example
          Aethor::Workspace::Binding::InstallationBinding
            .with_seed_binding!(product_root, binding: @binding) { seed }
        end

        private

        attr_reader :product_root, :mode

        def seed
          prepare_destination
          FileUtils.mkdir_p(pack_dir)
          write_example
          pack_dir
        end

        def write_example
          FileUtils.cp(File.join(example_root, Schema::WORKSPACE_FILE), pack_dir)
          self.class.eject(product_root)
          name_workspace
        end

        def name_workspace
          name = self.class.workspace_name(product_root)
          Support::YamlWriter.update(Paths.workspace_path(product_root)) do |writer|
            writer
              .set(%w[metadata name], name)
              .set(%w[metadata displayName], File.basename(product_root))
              .set(%w[network domain], "#{name}.localhost")
          end
        end

        def pack_dir
          Paths.pack_dir(product_root)
        end

        def example_root
          self.class.example_root
        end

        def ensure_example
          return if File.directory?(example_root)

          raise ValidationError, ["workspace pack example missing: #{example_root}"]
        end

        def prepare_destination
          return unless File.exist?(pack_dir)
          unless mode == MODE_REPLACE
            raise ValidationError, ["pack already exists: #{pack_dir} (pass force to replace)"]
          end

          FileUtils.rm_rf(pack_dir)
        end
      end
    end
  end
end
