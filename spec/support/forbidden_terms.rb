# frozen_string_literal: true

require "open3"

# Scans the public files of the repository for terms that must not appear in them.
#
# The built-in list is generic. A git-ignored +.forbidden_terms+ file in the repository
# root may add one case-insensitive regexp per line (+#+ starts a comment).
class ForbiddenTerms
  # One forbidden term found at +path:line+.
  Hit = Data.define(:path, :line, :pattern) do
    class << self
      # @param path [String]
      # @param numbered_line [Array(String, Integer)] text and line number
      # @param patterns [Array<Regexp>]
      # @return [Array<Hit>]
      def scan(path, numbered_line, patterns)
        text, line = numbered_line
        clean = text.scrub
        patterns.select { |pattern| clean.match?(pattern) }.map { |pattern| new(path:, line:, pattern:) }
      end
    end

    def to_s = "#{path}:#{line}: #{pattern.source}"
  end

  # Built-in patterns.
  module Patterns
    COMMON = [
      /aethor-pro/i,
      /opentofu/i,
      /\baws\b/i,
      /\biac\b/i,
      /ProAdapters/i,
      /environment.?compute/i,
      /remote[_ ](configuration|target|resolution|inventory|runtime|apply|plan|profile)/i,
      %r{configurations/remote}i,
      %r{\.aethor/remote}i,
      /Remote(Target|Inventory|Resolution|Configuration)/,
    ].freeze
    # Not checked in {Scope::DOCUMENTS}.
    BARE_WORD = /\bpro\b/i
  end

  # Which files are scanned.
  module Scope
    # Glob patterns, relative to the repository root.
    DOCUMENTS = %w[README.md CHANGELOG.md CONTRIBUTING.md AGENTS.md docs/**/*.md].freeze
    TRACKED_TREES = %w[spec script .github].freeze
    # The gate itself has to spell the terms it looks for.
    GATE_FILES = %w[spec/support/forbidden_terms.rb spec/package/forbidden_terms_spec.rb].freeze
    # Legal files and bundled third-party code may name other products; they are not scanned.
    LEGAL_FILES = %w[
      CLA.md
      CODE_OF_CONDUCT.md
      lib/aethor/pipeline/rendering/workspace_apps/templates/fonts/OFL.txt
      LICENSE.txt
      NOTICE
      TRADEMARKS.md
    ].freeze
    EXTRA_FILE = ".forbidden_terms"

    class << self
      # @param path [String] repository-relative path
      # @return [Boolean] whether +path+ is a {DOCUMENTS} file
      def document?(path)
        DOCUMENTS.any? { |pattern| File.fnmatch?(pattern, path, File::FNM_PATHNAME) }
      end
    end
  end

  # @param root [String] repository root
  def initialize(root)
    @root = root
  end

  # @return [Array<Hit>]
  def hits
    files.flat_map { |path| hits_in(path) }
  end

  # @return [Array<String>] repository-relative paths that are scanned
  def files
    candidates = manifest_files + ["aethor.gemspec"] + tracked_files + document_files
    (candidates - Scope::GATE_FILES - Scope::LEGAL_FILES)
      .uniq
      .select { |path| File.file?(File.join(@root, path)) }
      .sort
  end

  # @return [Array<Regexp>] patterns from the optional extra file
  def extra_patterns
    path = File.join(@root, Scope::EXTRA_FILE)
    return [] unless File.file?(path)

    File.readlines(path, chomp: true).map { |line| line.sub(/#.*/, "").strip }.reject(&:empty?).map do |text|
      Regexp.new(text, Regexp::IGNORECASE)
    end
  end

  # @param path [String]
  # @return [Array<Regexp>] patterns that apply to +path+
  def patterns_for(path)
    base = Patterns::COMMON + extra_patterns
    Scope.document?(path) ? base : base + [Patterns::BARE_WORD]
  end

  private

  def document_files
    Scope::DOCUMENTS.flat_map { |pattern| Dir.glob(pattern, base: @root) }
  end

  def hits_in(path)
    patterns = patterns_for(path)
    File.foreach(File.join(@root, path)).with_index(1).flat_map { |text, line| Hit.scan(path, [text, line], patterns) }
  end

  def manifest_files
    File.readlines(File.join(@root, "MANIFEST"), chomp: true).grep_v(%r{\A(spec/|\z)})
  end

  def tracked_files
    listing, = Open3.capture2("git", "ls-files", "-z", "--", *Scope::TRACKED_TREES, chdir: @root)
    listing.split("\0")
  end
end
