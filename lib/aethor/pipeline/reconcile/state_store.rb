# frozen_string_literal: true

require "fileutils"
require "yaml"

require_relative "../pack/paths"
require_relative "checkpoint"
require_relative "errors"
require_relative "state_path_layout"

module Aethor
  module Pipeline
    module Reconcile
      # Persists apply checkpoints under `.aethor/state/apply/<configuration>/<profile>/<instance|_>/`.
      class StateStore
        # @param product_root [String]
        # @param target [Target]
        def initialize(product_root, target)
          @product_root = product_root
          @target = target
        end

        # @return [Checkpoint, nil]
        def load
          path = checkpoint_path
          return unless File.file?(path)

          parse_file(path)
        end

        # @param checkpoint [Checkpoint]
        # @return [Checkpoint]
        def save(checkpoint)
          path = checkpoint_path
          FileUtils.mkdir_p(File.dirname(path))
          File.write(path, YAML.dump(checkpoint.to_h))
          checkpoint
        end

        # @return [Boolean] true when a file was removed
        def clear
          path = checkpoint_path
          return false unless File.file?(path)

          File.delete(path)
          true
        end

        # @return [String]
        def checkpoint_path
          Pack::Paths.apply_checkpoint_path(@product_root, path_segments)
        end

        private

        def path_segments
          StatePathLayout.segments_for(@target)
        end

        def parse_file(path)
          raw = YAML.safe_load_file(path, permitted_classes: [Time], aliases: true) || {}
          Checkpoint.from_hash(raw)
        rescue Psych::Exception => error
          raise Error, ["invalid apply checkpoint at #{path}: #{error.message}"]
        end
      end
    end
  end
end
