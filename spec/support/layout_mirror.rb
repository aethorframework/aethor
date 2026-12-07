# frozen_string_literal: true

# How `spec/aethor/` mirrors `lib/aethor/`: the spec of `lib/aethor/<path>.rb` is `spec/aethor/<path>_spec.rb`.
#
# - A spec with no lib file at its path is never allowed.
# - A lib file in the strict set must have its spec: the commands, their interactors, the adapters and
#   the engine of each stage.
# - Any other lib file without a spec must be listed in `dev/mirror_allowlist.yml` (`unmirrored`). The
#   list may only shrink: a new file needs its spec, and a file that got one leaves the list.
class LayoutMirror
  STRICT = %r{\A(cli/commands/|interactors/commands/|adapters/)|/engine\z}

  # @param root [String] repository root
  def initialize(root)
    @root = root
  end

  # @return [Array<String>] the spec files with no lib file at their mirrored path
  def orphan_specs
    (spec_paths - lib_paths).map { |path| "spec/aethor/#{path}_spec.rb" }
  end

  # @return [Array<String>] the lib files of the strict set that have no spec
  def strict_unmirrored
    unmirrored.grep(STRICT).map { |path| "lib/aethor/#{path}.rb" }
  end

  # @return [Array<String>] the lib files outside the strict set that have no spec
  def other_unmirrored
    unmirrored.grep_v(STRICT).map { |path| "lib/aethor/#{path}.rb" }
  end

  private

  def unmirrored
    (lib_paths - spec_paths).sort
  end

  def lib_paths
    paths("lib/aethor/**/*.rb", "lib/aethor/", ".rb")
  end

  def spec_paths
    paths("spec/aethor/**/*_spec.rb", "spec/aethor/", "_spec.rb")
  end

  def paths(glob, prefix, suffix)
    Dir.glob(glob, base: @root).map { |path| path.delete_prefix(prefix).delete_suffix(suffix) }
  end
end
