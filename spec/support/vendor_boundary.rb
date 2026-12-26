# frozen_string_literal: true

# Where the name of a tool may appear.
#
# Nothing under `lib/` or `config/locales/` names a vendor (Traefik, mkcert, Consul, Prometheus...)
# unless it lives in an adapter: `lib/aethor/adapters/` and `config/locales/adapters/`. The vendors are
# the module names under `modules/` and the host tools in {HOST_TOOLS}. Git and apt are not listed:
# `git` and `apt-get` are the vocabulary of the platform, not a tool it could swap. Docker is a vendor like
# the others: its runtime adapter holds what aethor asks of it.
#
# There is no allowlist: a tool named anywhere else is a missing adapter method, a string to
# interpolate from the adapter, or a comment to reword.
class VendorBoundary
  # Adapters and the strings they print are where the names belong.
  ALLOWED = %r{\A(?:lib/aethor/adapters/|config/locales/adapters/)}
  HOST_TOOLS = %w[mise podman homebrew lefthook pacman].freeze
  # Not tools aethor could swap: the vocabulary of the platform.
  PLATFORM = %w[git apt].freeze
  SCANNED = %w[lib/**/*.rb config/locales/**/*.yml].freeze

  class << self
    # The ids of every registered adapter (+nginx+ has no module), but the platform's vocabulary.
    # @return [Array<String>]
    def adapter_ids
      Aethor::Adapters::Kinds::ALL.flat_map { |kind| Aethor::Adapters::Registry.ids(kind.id) } - PLATFORM
    end
  end

  # @param root [String] repository root
  def initialize(root)
    @root = root
  end

  # @return [Array<String>] the vendor names, lower case
  def vendors
    @vendors ||= (Dir.children(File.join(@root, "modules")).sort + HOST_TOOLS + self.class.adapter_ids).uniq
  end

  # @return [Hash{String => Array<String>}] each file outside an adapter with the vendors it names
  def found
    files.each_with_object({}) do |path, result|
      names = named_in(File.read(File.join(@root, path)))
      result[path] = names unless names.empty?
    end
  end

  private

  def files
    SCANNED.flat_map { |glob| Dir.glob(glob, base: @root) }.reject { |path| path.match?(ALLOWED) }.sort
  end

  def named_in(text)
    vendors.select { |vendor| text.match?(/\b#{Regexp.escape(vendor)}\b/i) }
  end
end
