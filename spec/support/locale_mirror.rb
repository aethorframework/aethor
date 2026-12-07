# frozen_string_literal: true

# How `config/locales/` mirrors `lib/aethor/`.
#
# A locale file `config/locales/<path>/<lang>.yml` belongs to the lib file `lib/aethor/<path>.rb`, and the
# keys in it start with the dotted path (`interactors.steps.workspace.seed`). A class that prints names
# that path in `SCOPE` and calls `translate(:key)`.
#
# Strings several files print live with their owner, and the files that borrow them keep a `SCOPE` that
# is not their own path. Those files are listed in `dev/mirror_allowlist.yml` (`shared_scopes`), with the
# reason; the list may only shrink.
class LocaleMirror
  SCOPE_CONSTANT = /^\s*[A-Z_]*SCOPE = "([a-z_.]+)"/
  # `I18n.t("a.b.c", ...)` whose key is a plain string (no interpolation).
  LITERAL_KEY = /I18n\.t\("([a-z_]+(?:\.[a-z_]+)+)"/

  # One lib file and the translation keys it names.
  Source = Data.define(:path, :text) do
    # @return [String] the dotted path of the file (`interactors.steps.workspace.seed`)
    def own_scope
      path.delete_prefix("lib/aethor/").delete_suffix(".rb").tr("/", ".")
    end

    # @return [Array<String>] the literals assigned to a `SCOPE` constant
    def scopes
      text.scan(SCOPE_CONSTANT).flatten
    end

    # @return [Boolean] whether it declares a scope that is neither its path nor a key below it
    def borrowing?
      scopes.any? { |scope| scope != own_scope && !scope.start_with?("#{own_scope}.") }
    end

    # @return [Array<String>] `path: scope` for each declared scope with no translations
    def unknown_scopes
      scopes.reject { |scope| I18n.exists?(scope, :en) }.map { |scope| "#{path}: #{scope}" }
    end

    # @return [Array<String>] `path: key` for each literal `I18n.t("...")` with no translation
    def unknown_literal_keys
      text.scan(LITERAL_KEY).flatten.reject { |key| I18n.exists?(key, :en) }.map { |key| "#{path}: #{key}" }
    end
  end

  # @param root [String] repository root
  def initialize(root)
    @root = root
  end

  # @return [Array<String>] locale directories (`interactors/steps/workspace/seed`) that hold a locale file
  def locale_dirs
    Dir
      .glob("config/locales/**/*.yml", base: @root)
      .map { |path| File.dirname(path).delete_prefix("config/locales/") }
      .uniq
      .sort
  end

  # @return [Array<String>] locale directories with no lib file at their path
  def orphan_dirs
    locale_dirs.reject { |dir| File.file?(File.join(@root, "lib/aethor", "#{dir}.rb")) }
  end

  # @return [Array<String>] lib files whose scope is not their own path, nor a key below it
  def borrowed_scopes
    sources.select(&:borrowing?).map(&:path)
  end

  # @return [Array<String>] `path: scope` for each scope with no keys in the locales
  def unknown_scopes
    sources.flat_map(&:unknown_scopes)
  end

  # @return [Array<String>] `path: key` for each literal `I18n.t("...")` with no translation
  def unknown_literal_keys
    sources.flat_map(&:unknown_literal_keys)
  end

  # A count reads "1 repo" or "2 repos" (the I18n forms +one+ and +other+), never "repo(s)".
  #
  # @return [Array<String>] `path:line` of each locale line with an `(s)` plural
  def marked_plurals
    Dir.glob("config/locales/**/*.yml", base: @root).sort.flat_map { |path| plural_lines(path) }
  end

  private

  def plural_lines(path)
    File.readlines(File.join(@root, path)).each_with_index.filter_map do |line, index|
      "#{path}:#{index + 1}" if line.match?(/\w\(s\)/)
    end
  end

  def sources
    @sources ||= Dir.glob("lib/aethor/**/*.rb", base: @root).sort.map do |path|
      Source.new(path:, text: File.read(File.join(@root, path)))
    end
  end
end
