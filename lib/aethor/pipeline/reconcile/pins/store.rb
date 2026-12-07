# frozen_string_literal: true

require_relative "../../lock/parser"
require_relative "../../pack/paths"
require_relative "../errors"
require_relative "../state_path_layout"
require_relative "document"
require_relative "lock_digests"
require_relative "yaml_file"

module Aethor
  module Pipeline
    module Reconcile
      module Pins
        # Loads/saves target pin overlays and merges them with product `aethor.lock` digests.
        class Store
          # Effective digests after pin-over-lock merge.
          Effective = Data.define(:modules, :apps, :document, :applied) do
            # @param name [String]
            # @return [String, nil]
            def app_digest(name)
              apps[name.to_s]
            end
          end

          # @param product_root [String]
          # @param target [Target]
          def initialize(product_root, target)
            @product_root = product_root
            @target = target
          end

          # @return [Document]
          def load_document
            Document.build(YamlFile.read(pins_path, "pins"))
          end

          # @return [Applied]
          def load_applied
            Applied.build(YamlFile.read(applied_path, "applied pins"))
          end

          # Pin digests override lock digests for the same key; lock fills gaps.
          #
          # @param lock [Lock::Document, nil]
          # @return [Effective]
          def merge(lock = load_lock)
            document = load_document
            Effective.new(
              modules: LockDigests.new(lock).to_h.merge(document.modules).freeze,
              apps: document.apps,
              document:,
              applied: load_applied,
            )
          end

          # @param applied [Applied]
          # @return [Applied]
          def save_applied(applied)
            YamlFile.write(applied_path, applied.to_h)
            applied
          end

          # @return [String]
          def pins_path
            Pack::Paths.pins_path(@product_root, path_segments)
          end

          # @return [String]
          def applied_path
            Pack::Paths.pins_applied_path(@product_root, path_segments)
          end

          private

          def path_segments
            StatePathLayout.segments_for(@target)
          end

          def load_lock
            path = Pack::Paths.lock_path(@product_root)
            return unless File.file?(path)

            Lock::Parser.load(path)
          rescue Lock::ValidationError
            nil
          end
        end
      end
    end
  end
end
