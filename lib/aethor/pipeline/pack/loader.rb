# frozen_string_literal: true

require_relative "../../extensions"
require_relative "workspace/parser"
require_relative "errors"
require_relative "paths"
require_relative "schema"
require_relative "skipped_services"
require_relative "configuration_layout"
require_relative "configuration_parser"
require_relative "local_source"
require_relative "variant_check"

module Aethor
  module Pipeline
    module Pack
      # Loaded product-root pack: the workspace and the configuration documents.
      #
      # +configurations+ maps names to documents (+local+ plus the documents of extension kinds).
      # +unsupported_configurations+ lists names of files no installed kind owns.
      Bundle = Data.define(:product_root, :workspace, :configurations, :unsupported_configurations) do
        # @param product_root [String]
        # @param workspace [Workspace::Document]
        # @param configurations [Hash{String => #mode}]
        # @param unsupported_configurations [Array<String>]
        def initialize(product_root:, workspace:, configurations:, unsupported_configurations: [])
          super(
            product_root:,
            workspace:,
            configurations: configurations.freeze,
            unsupported_configurations: unsupported_configurations.freeze,
          )
        end

        # @return [ConfigurationDocument]
        def local_configuration
          configurations.fetch(Schema::LOCAL_CONFIGURATION)
        end
      end

      # Loads a complete `.aethor/` pack from a product root directory.
      class Loader
        class << self
          # @param product_root [String]
          # @return [Bundle]
          # @raise [ValidationError]
          def load(product_root)
            new(product_root).load
          end

          # @param product_root [String]
          # @return [void]
          # @raise [ValidationError] naming every retired entry the pack still has
          def refuse_retired_files(product_root)
            pack = Paths.pack_dir(product_root)
            messages = Schema::RETIRED_ENTRIES.filter_map do |name, key|
              path = File.join(pack, name)
              ValidationError.retired_message(key, path) if File.exist?(path)
            end
            raise ValidationError, messages unless messages.empty?
          end
        end

        # @param product_root [String]
        def initialize(product_root)
          @product_root = File.expand_path(product_root)
        end

        # @return [Bundle]
        # @raise [ValidationError]
        def load
          ensure_pack_dir
          self.class.refuse_retired_files(product_root)
          Bundle.new(
            product_root:,
            workspace: load_workspace,
            configurations: load_configurations,
            unsupported_configurations: layout.unsupported_names,
          )
        end

        private

        attr_reader :product_root

        # The pack raises one error class, so a bad workspace.yml reaches the user as a message.
        def load_workspace
          Workspace::Parser.load(Paths.workspace_path(product_root)).without(SkippedServices.names(product_root))
        rescue Workspace::ValidationError => error
          raise ValidationError, error.messages
        end

        def ensure_pack_dir
          pack = Paths.pack_dir(product_root)
          return if File.directory?(pack)

          raise ValidationError, ["pack directory missing: #{pack}"]
        end

        # Loads +local.yml+ (or the contract and the variants) and the files of every installed extension kind,
        # keyed by configuration name. Other files are listed as unsupported, not loaded.
        #
        # @return [Hash{String => #mode}]
        def load_configurations
          errors = layout.errors + VariantCheck.errors(product_root)
          raise ValidationError, errors unless errors.empty?

          Extensions.configuration_kinds.reduce(local_documents) { |all, kind| all.merge(kind_documents(kind)) }
        end

        # @return [Hash{String => ConfigurationDocument}]
        def local_documents
          { Schema::LOCAL_CONFIGURATION => ConfigurationParser.parse(LocalSource.raw(product_root)) }
        end

        # @param kind [Extensions::ConfigurationKind]
        # @return [Hash{String => #mode}]
        def kind_documents(kind)
          layout.kind_names(kind).to_h do |name|
            [name, ConfigurationParser.load(Paths.configuration_path(product_root, name, kind:), kind:)]
          end
        end

        def layout
          @layout ||= ConfigurationLayout.new(product_root)
        end
      end
    end
  end
end
