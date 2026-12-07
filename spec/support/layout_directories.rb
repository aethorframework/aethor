# frozen_string_literal: true

# The directories of `lib/aethor/`: the top level is the layout of `lib/aethor/README.md`, and every
# directory says what goes in it.
#
# - A top-level directory or file that the layout does not name fails, so a new one is a decision, not
#   an accident.
# - Every directory has a `README.md`, except the asset directories of templates (fonts, icons, files a
#   renderer copies), which hold no code.
class LayoutDirectories
  TOP_LEVEL = %w[
    adapters
    boot
    cli
    config
    extensions
    host
    interactors
    pipeline
    presenters
    support
    workspace
    README.md
    cli.rb
    extensions.rb
    version.rb
  ].freeze
  ASSETS = %r{(\A|/)templates(/|\z)}

  # @param root [String] repository root
  def initialize(root)
    @root = root
    @lib = File.join(root, "lib/aethor")
  end

  # @return [Array<String>] the entries of lib/aethor/ the layout does not name
  def unexpected_top_level
    (Dir.children(@lib) - TOP_LEVEL).sort
  end

  # @return [Array<String>] the directories under lib/aethor/ with no README.md, relative to the root
  def missing_readmes
    directories.reject { |dir| File.file?(File.join(@root, dir, "README.md")) }
  end

  private

  def directories
    code = Dir.glob("**/", base: @lib).grep_v(ASSETS).map { |dir| "lib/aethor/#{dir.chomp("/")}" }
    ["lib/aethor", *code].sort
  end
end
