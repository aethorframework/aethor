# frozen_string_literal: true

require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      # Resolves filesystem paths for a product-root workspace pack.
      #
      # +workspace.yml+ is the only file a pack must have. The packaged example ({#example_root}) holds the
      # defaults: the capabilities a +workspace.yml+ without them takes, and the host's choices +host.yml+ does not
      # make ({#example_host_path}).
      module Paths
        EXAMPLE_RELATIVE = File.join("examples", "workspace-pack").freeze
        COMMUNITY_GEM_NAME = "aethor"
        HOST_EXAMPLE = "host.yml"

        module_function

        # @return [String] the directory of the packaged sample pack: the source of the defaults
        def example_root
          candidates = [File.expand_path("../../../../#{EXAMPLE_RELATIVE}", __dir__)]
          if defined?(Gem) && (spec = Gem.loaded_specs[COMMUNITY_GEM_NAME])
            candidates << File.join(spec.full_gem_path, EXAMPLE_RELATIVE)
          end
          candidates.find { |path| File.directory?(path) } || candidates.first
        end

        # @return [String] the packaged defaults of the host's choices (+kind: Host+)
        def example_host_path
          File.join(File.dirname(example_root), HOST_EXAMPLE)
        end

        # @param product_root [String]
        # @return [String]
        def pack_dir(product_root)
          File.join(product_root, Schema::PACK_DIR_NAME)
        end

        # @param product_root [String]
        # @return [String]
        def state_dir(product_root)
          File.join(pack_dir(product_root), Schema::STATE_DIR_NAME)
        end

        # @param product_root [String]
        # @return [String]
        def workspace_path(product_root)
          File.join(pack_dir(product_root), Schema::WORKSPACE_FILE)
        end

        # @param product_root [String]
        # @return [String] +.aethor/profiles/+, the variants' directory
        def profiles_dir(product_root)
          File.join(pack_dir(product_root), Schema::PROFILES_DIR_NAME)
        end

        # @param product_root [String]
        # @return [String] +.aethor/local.yml+: the name of the local configuration, built from +workspace.yml+ and
        #   +host.yml+ ({LocalSource}); the file of earlier releases is refused, not read
        def local_configuration_path(product_root)
          File.join(pack_dir(product_root), Schema::LOCAL_FILE)
        end

        # @param product_root [String]
        # @return [String] +.aethor/state/skip+: the services this machine leaves out
        def skip_path(product_root)
          File.join(state_dir(product_root), Schema::SKIP_FILE)
        end

        # @param product_root [String]
        # @param kind [Extensions::ConfigurationKind]
        # @return [String] the directory an extension kind owns in +.aethor/+
        def kind_dir(product_root, kind)
          File.join(pack_dir(product_root), kind.directory)
        end

        # Local lives at +.aethor/local.yml+; a kind's files live in its directory.
        #
        # @param product_root [String]
        # @param configuration [String]
        # @param kind [Extensions::ConfigurationKind, nil]
        # @return [String]
        def configuration_path(product_root, configuration, kind: nil)
          return local_configuration_path(product_root) unless kind

          File.join(kind_dir(product_root, kind), "#{configuration}.yml")
        end

        # @param product_root [String]
        # @return [String]
        def active_profile_path(product_root)
          File.join(state_dir(product_root), Schema::ACTIVE_PROFILE_FILE)
        end

        # @!method apply_state_dir(product_root, segments)
        #   Apply checkpoint directory for a reconcile target.
        #   @param product_root [String]
        #   @param segments [Array<String>] from {Reconcile::StatePathLayout.segments_for}
        #   @return [String]
        # @!method pins_state_dir(product_root, segments)
        #   Pin overlay directory for a reconcile target.
        #   @param product_root [String]
        #   @param segments [Array<String>] from {Reconcile::StatePathLayout.segments_for}
        #   @return [String]
        {
          apply_state_dir: Schema::APPLY_STATE_DIR,
          pins_state_dir: Schema::PINS_STATE_DIR,
        }.each do |name, area|
          define_method(name) do |product_root, segments|
            File.join(state_dir(product_root), area, *segments)
          end
          module_function name
        end

        # @!method apply_checkpoint_path(product_root, segments)
        #   @param product_root [String]
        #   @param segments [Array<String>] from {Reconcile::StatePathLayout.segments_for}
        #   @return [String]
        # @!method pins_path(product_root, segments)
        #   @param product_root [String]
        #   @param segments [Array<String>] from {Reconcile::StatePathLayout.segments_for}
        #   @return [String]
        # @!method pins_applied_path(product_root, segments)
        #   @param product_root [String]
        #   @param segments [Array<String>] from {Reconcile::StatePathLayout.segments_for}
        #   @return [String]
        {
          apply_checkpoint_path: [:apply_state_dir, Schema::APPLY_CHECKPOINT_FILE],
          pins_path: [:pins_state_dir, Schema::PINS_FILE],
          pins_applied_path: [:pins_state_dir, Schema::PINS_APPLIED_FILE],
        }.each do |name, (directory, file)|
          define_method(name) do |product_root, segments|
            File.join(public_send(directory, product_root, segments), file)
          end
          module_function name
        end

        # Low-level segment builder. Prefer {Reconcile::StatePathLayout.segments_for} for Targets.
        #
        # @param configuration [String]
        # @param profile [String] profile segment of the target
        # @param instance [String, nil]
        # @return [Array<String>]
        def apply_path_segments(configuration:, profile:, instance: nil)
          text = instance.to_s
          segment = text.empty? ? Schema::NIL_INSTANCE_SEGMENT : text
          [configuration.to_s, profile.to_s, segment]
        end

        # Alias for pin path segments (same target axes as apply).
        #
        # @!method pins_path_segments(configuration:, profile:, instance: nil)
        #   @param configuration [String]
        #   @param profile [String]
        #   @param instance [String, nil]
        #   @return [Array<String>]
        alias_method :pins_path_segments, :apply_path_segments
        module_function :pins_path_segments

        # @param product_root [String]
        # @return [String]
        def lock_path(product_root)
          File.join(product_root, Schema::LOCK_FILE)
        end

        # @param product_root [String]
        # @return [String]
        def render_dir(product_root)
          File.join(product_root, Schema::RENDER_DIR_NAME)
        end
      end
    end
  end
end
