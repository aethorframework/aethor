# frozen_string_literal: true

require_relative "../../extensions"
require_relative "../../pipeline/product_root"
require_relative "../../pipeline/pack/loader"
require_relative "installation_errors"
require_relative "installation_state"

module Aethor
  module Workspace
    module Binding
      # Single-workspace installation binding lifecycle.
      #
      # Owns claim-bind, match enforcement, post-seed bind, and explicit rebind.
      # The +:installation_binding+ extension policy turns enforcement off. Explicit
      # ephemeral ProductRoots (test override only) never create or modify
      # persistent installation state. Ordinary OS-temp paths are refused — they
      # are not a binding bypass.
      module InstallationBinding
        LIVE_HINT = "Pass -w / set AETHOR_PRODUCT_ROOT to the bound root, " \
          "or run `aethor init --rebind` in the workspace that should own the binding."
        # Whether a seed may move a live binding (+:move+) or must keep it (+:keep+).
        SEED_BINDINGS = { keep: false, move: true }.freeze

        class << self
          # Enforce the installation binding for a genuine workspace operation.
          #
          # Unbound durable Community workspaces are claim-bound. Mismatched
          # roots are refused. Explicit ephemeral roots are ignored. Ordinary
          # OS-temp roots without the test override are refused.
          #
          # @param root [String]
          # @return [String] canonical root
          # @raise [InstallationError]
          # @raise [Pipeline::Pack::ValidationError]
          def enforce!(root = Pipeline::ProductRoot.current)
            expanded = File.expand_path(root.to_s)
            canonical = bindable_root(expanded)
            return expanded unless canonical

            InstallationState.with_lock { enforce_locked!(canonical) }
          end

          # Run a durable Community seed under the installation lock.
          #
          # Validates the binding before +seed+, then claim-binds only after
          # +seed+ returns successfully. Explicit ephemeral roots and a disabled binding skip
          # the lock. Ordinary OS-temp roots without the test override are refused.
          #
          # A seed may replace the binding when the bound root no longer holds a workspace pack
          # (stale), or when +rebind+ asks for it explicitly. Otherwise a different bound root
          # is refused, as for any other workspace operation.
          #
          # @param root [String]
          # @param binding [Symbol] +:keep+, or +:move+ to move the binding to +root+ after a
          #   successful seed
          # @yield
          # @return [Object] block result
          # @raise [InstallationError]
          # @raise [Pipeline::Pack::ValidationError]
          def with_seed_binding!(root, binding: :keep, &)
            canonical = bindable_root(File.expand_path(root.to_s))
            return yield unless canonical

            InstallationState.with_lock { seed_locked(canonical, seed_move?(binding), &) }
          end

          # Explicit relocation of the installation binding.
          #
          # @param target [String]
          # @return [Hash] +:previous+ / +:current+ canonical paths
          # @raise [InstallationError]
          def rebind!(target)
            canonical = rebind_target(target)
            InstallationState.with_lock { relocate(canonical) }
          end

          # @param path [String]
          # @return [String]
          def canonicalize(path)
            expanded = File.expand_path(path.to_s)
            return File.realpath(expanded) if File.exist?(expanded)

            canonicalize_missing(expanded)
          end

          private

          # @return [String, nil] canonical root when the binding applies to +expanded+
          def bindable_root(expanded)
            return unless Extensions.policy(:installation_binding)

            Pipeline::ProductRoot.require_durable!(expanded)
            canonicalize(expanded) unless Pipeline::ProductRoot.ephemeral_execution?(expanded)
          end

          def enforce_locked!(canonical)
            binding = InstallationState.read
            return claim!(canonical) unless binding

            bound = binding.product_root
            raise mismatch_error(bound, canonical) unless same_root?(bound, canonical)

            canonical
          end

          def seed_locked(canonical, rebind)
            bound = InstallationState.read&.product_root
            return yield if bound && same_root?(bound, canonical)
            raise mismatch_error(bound, canonical) if bound && !rebind && !stale?(bound)

            yield.tap { InstallationState.write(canonical) }
          end

          def seed_move?(binding)
            SEED_BINDINGS.fetch(binding) { raise ArgumentError, "unknown seed binding #{binding.inspect}" }
          end

          # @param bound [String]
          # @return [Boolean] whether the bound root no longer holds a workspace pack
          def stale?(bound)
            !Pipeline::ProductRoot.pack?(bound)
          end

          def rebind_target(target)
            raise InstallationError, [unavailable_rebind_message] unless Extensions.policy(:installation_binding)

            expanded = validated_rebind_path(target.to_s.strip)
            verify_initialized!(expanded)
            canonicalize(expanded)
          end

          def validated_rebind_path(raw)
            raise InstallationError, ["Community rebind requires an explicit ProductRoot path"] if raw.empty?

            expanded = File.expand_path(raw)
            if Pipeline::ProductRoot.system_temp?(expanded)
              raise InstallationError, [temporary_rebind_message(expanded)]
            end
            raise InstallationError, [missing_pack_message(expanded)] unless Pipeline::ProductRoot.pack?(expanded)

            expanded
          end

          def relocate(canonical)
            previous = InstallationState.read
            InstallationState.write(canonical)
            { previous: previous&.product_root, current: canonical }
          end

          def claim!(canonical)
            InstallationState.write(canonical)
            canonical
          end

          def same_root?(left, right)
            canonicalize(left) == canonicalize(right)
          end

          def verify_initialized!(root)
            Pipeline::Pack::Loader.load(root)
          rescue Pipeline::Pack::ValidationError, Psych::Exception, Errno::ENOENT => error
            raise InstallationError,
              ["Community rebind target is not a valid initialized workspace at #{root}: #{error.message}"]
          end

          def canonicalize_missing(expanded)
            dirname = File.dirname(expanded)
            return expanded if dirname == expanded

            File.join(File.realpath(dirname), File.basename(expanded))
          rescue Errno::ENOENT
            expanded
          end

          def mismatch_error(bound_root, requested_root)
            bound, hint = mismatch_parts(bound_root, requested_root)
            InstallationError.new(
              [
                "Community installation is bound to ProductRoot #{bound}. Refusing #{requested_root}. #{hint}",
              ]
            )
          end

          def mismatch_parts(bound_root, requested_root)
            return [bound_root, LIVE_HINT] unless stale?(bound_root)

            ["#{bound_root}, which no longer holds a workspace pack", stale_hint(requested_root)]
          end

          def stale_hint(requested_root)
            "Run `aethor init --rebind -w #{requested_root}` to move the binding here, " \
              "or `aethor init` in the directory of a new workspace."
          end

          def missing_pack_message(root)
            "Community rebind target is not an initialized workspace at #{root} " \
              "(missing #{File.join(root, Pipeline::ProductRoot::PACK_DIR, Pipeline::ProductRoot::WORKSPACE_FILE)})"
          end

          def temporary_rebind_message(root)
            "Community rebind refuses OS temporary ProductRoot at #{root}"
          end

          def unavailable_rebind_message
            "aethor init --rebind is not available in this installation"
          end
        end
      end
    end
  end
end
