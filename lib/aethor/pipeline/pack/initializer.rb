# frozen_string_literal: true

require "fileutils"

require_relative "../../workspace/binding/installation_binding"
require_relative "../../workspace/binding/installation_errors"
require_relative "errors"
require_relative "paths"
require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      # Seeds a product-root `.aethor/` directory with the sample `workspace.yml` of `examples/workspace-pack/`.
      #
      # `local.yml` is not copied: the pack uses the packaged default until {.eject} writes it.
      #
      # Cross-ProductRoot installation binding is delegated to {Aethor::Workspace::Binding::InstallationBinding}
      # (bind only after successful seed).
      class Initializer
        # The files a pack may have besides +workspace.yml+, which the packaged defaults stand for.
        DEFAULT_FILES = [File.join(Schema::PROFILES_DIR_NAME, "minimal.yml")].freeze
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

          # Writes the packaged defaults the pack lacks, so they can be edited. It never overwrites a file.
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
          FileUtils.mkdir_p(File.dirname(pack_dir))
          FileUtils.mkdir_p(pack_dir)
          FileUtils.cp(File.join(example_root, Schema::WORKSPACE_FILE), pack_dir)
          pack_dir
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
