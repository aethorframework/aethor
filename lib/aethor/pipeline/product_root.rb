# frozen_string_literal: true

require "tmpdir"

require_relative "pack/errors"

module Aethor
  module Pipeline
    # Resolves the product root where `.aethor/` pack YAML and artifacts live.
    #
    # Precedence: process override (CLI +-w+) → +AETHOR_PRODUCT_ROOT+ → walk-up from
    # +Dir.pwd+ for +.aethor/workspace.yml+ (ceiling +/+) → +Dir.pwd+ when no pack.
    #
    # Pack state hangs off this root via {Pack::Paths}. Operator workflows must resolve a
    # durable filesystem location, not OS temporary storage, unless an explicit test
    # override is active.
    module ProductRoot
      ENV_KEY = "AETHOR_PRODUCT_ROOT"
      TEMP_OVERRIDE_ENV = "AETHOR_ALLOW_TEMP_PRODUCT_ROOT"
      PACK_DIR = ".aethor"
      WORKSPACE_FILE = "workspace.yml"

      # Thread-local storage keys for process-level overrides.
      module ThreadKeys
        OVERRIDE = :aethor_product_root_override
        TEMP_OVERRIDE = :aethor_allow_temp_product_root
      end

      class << self
        # Sets a process-level product root (CLI +-w+). Does not mutate +ENV+.
        #
        # @param root [String, nil] blank or +nil+ clears the override
        # @return [String, nil] expanded override, or +nil+ when cleared
        def override!(root)
          Thread.current[ThreadKeys::OVERRIDE] = normalize_optional(root)
        end

        # Applies {.override!} for the duration of the block, then restores prior value.
        #
        # @param root [String, nil]
        # @yield
        # @return [Object] block result
        def with_explicit(root)
          thread = Thread.current
          previous = thread[ThreadKeys::OVERRIDE]
          override!(root)
          yield
        ensure
          thread[ThreadKeys::OVERRIDE] = previous
        end

        # @return [String]
        def current
          located_root || File.expand_path(Dir.pwd)
        end

        # @param root [String, nil]
        # @return [Boolean]
        def pack?(root = current)
          File.file?(File.join(root, PACK_DIR, WORKSPACE_FILE))
        end

        # @param root [String, nil]
        # @return [String]
        # @raise [Pack::ValidationError]
        # @raise [Community::InstallationError]
        def require_pack!(root = current)
          raise Pack::ValidationError, [missing_pack_message(root)] unless pack?(root)

          enforce_community_installation!(root)
          root
        end

        # True when +root+ lies under OS temporary storage (+Dir.tmpdir+, +/tmp+). A path that exists is judged
        # by where it really is ({File.realpath}), so a link under +/tmp+ to a durable directory is durable.
        #
        # Location alone never permits skipping Community installation binding;
        # that exemption requires {.ephemeral_execution?}.
        #
        # @param root [String, nil]
        # @return [Boolean]
        def system_temp?(root = current)
          path = File.expand_path(root.to_s)
          under_system_temp_prefix?(File.exist?(path) ? File.realpath(path) : path)
        end

        # True when authoritative operational state may be written for +root+.
        #
        # @param root [String, nil]
        # @return [Boolean]
        def durable?(root = current)
          !system_temp?(root) || temp_override_allowed?
        end

        # Explicit ephemeral execution: OS-temp root plus test/harness override.
        #
        # @param root [String, nil]
        # @return [Boolean]
        def ephemeral_execution?(root = current)
          system_temp?(root) && temp_override_allowed?
        end

        # @param root [String, nil]
        # @return [String]
        # @raise [Pack::ValidationError]
        def require_durable!(root = current)
          expanded = File.expand_path(root.to_s)
          return expanded if durable?(expanded)

          raise Pack::ValidationError, [ephemeral_root_message(expanded)]
        end

        # Allows OS-temp ProductRoots for the duration of +block+ (tests/harnesses).
        #
        # @yield
        # @return [Object] block result
        def allow_temp_root
          thread = Thread.current
          previous = thread[ThreadKeys::TEMP_OVERRIDE]
          thread[ThreadKeys::TEMP_OVERRIDE] = true
          yield
        ensure
          thread[ThreadKeys::TEMP_OVERRIDE] = previous
        end

        private

        # Single-workspace gate. No-ops when the binding policy is off and for explicit
        # ephemeral execution (+{.allow_temp_root}+ / +AETHOR_ALLOW_TEMP_PRODUCT_ROOT+).
        #
        # @param root [String]
        # @return [void]
        # @raise [Community::InstallationError]
        # @raise [Pack::ValidationError]
        def enforce_community_installation!(root)
          require_relative "../workspace/binding/installation_binding"
          Aethor::Workspace::Binding::InstallationBinding.enforce!(root)
        end

        # @param path [String]
        # @return [Boolean]
        def under_system_temp_prefix?(path)
          system_temp_prefixes.any? { |prefix| under_prefix?(path, prefix) }
        end

        # Each prefix as written and as it really is (+/tmp+ is +/private/tmp+ on macOS).
        #
        # @return [Array<String>]
        def system_temp_prefixes
          [Dir.tmpdir, "/tmp"].flat_map do |prefix|
            expanded = File.expand_path(prefix)
            File.exist?(expanded) ? [expanded, File.realpath(expanded)] : [expanded]
          end.uniq
        end

        # @return [String, nil]
        def located_root
          Thread.current[ThreadKeys::OVERRIDE] || normalize_optional(ENV.fetch(ENV_KEY, nil)) || discover_from(Dir.pwd)
        end

        # @param root [String, nil]
        # @return [String, nil]
        def normalize_optional(root)
          value = root.to_s.strip
          return if value.empty?

          File.expand_path(value)
        end

        # @param start [String]
        # @return [String, nil]
        def discover_from(start)
          ancestors_from(start).find { |dir| pack?(dir) }
        end

        # @param start [String]
        # @return [Array<String>]
        def ancestors_from(start)
          dir = File.expand_path(start)
          [dir].tap { |list| append_parents!(list, dir) }
        end

        # @param list [Array<String>]
        # @param dir [String]
        # @return [void]
        def append_parents!(list, dir)
          parent = File.dirname(dir)
          return if parent == dir

          list << parent
          append_parents!(list, parent)
        end

        # @param path [String]
        # @param prefix [String]
        # @return [Boolean]
        def under_prefix?(path, prefix)
          path == prefix || path.start_with?("#{prefix}/")
        end

        # @return [Boolean]
        def temp_override_allowed?
          return true if Thread.current[ThreadKeys::TEMP_OVERRIDE]

          ENV.fetch(TEMP_OVERRIDE_ENV, "").to_s.strip == "1"
        end

        # @param root [String]
        # @return [String]
        def missing_pack_message(root)
          "product pack missing at #{File.join(root, PACK_DIR)} (run aethor init, or pass -w / set #{ENV_KEY})"
        end

        # @param root [String]
        # @return [String]
        def ephemeral_root_message(root)
          "product root refuses OS temporary storage at #{root} (use a directory that outlives a restart)"
        end
      end
    end
  end
end
