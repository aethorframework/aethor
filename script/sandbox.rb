# frozen_string_literal: true

require "fileutils"
require "open3"
require "rbconfig"
require_relative "../lib/aethor/version"

# Contributor helper behind +bin/sandbox+ and +rake sandbox+: builds the gem from this checkout
# and installs it in a sandbox, apart from the gems of the machine, so a change can be tried the
# way a user gets it. A shell in the sandbox workspace then runs +aethor+ from that install.
#
# The sandbox also has its own XDG state, data and cache directories, so its product root
# binding, skills and install preferences never touch those of a real aethor install. Docker,
# mise's runtimes and mkcert's local CA stay shared with the machine.
#
# Not packaged: +script/+ is outside MANIFEST.
class AethorSandbox
  # Raised when the gem cannot be built or installed.
  class Error < StandardError
  end

  XDG_KINDS = %w[state data cache].freeze

  # The sandbox directory; its paths are defined below.
  Layout = Data.define(:home)
  # Outcome of a captured command: whether it succeeded and its combined output.
  Result = Data.define(:success, :output)

  class << self
    # @return [String] +$AETHOR_SANDBOX+, or +aethor/sandbox+ in the user cache directory
    def default_home
      ENV.fetch("AETHOR_SANDBOX") do
        File.join(ENV.fetch("XDG_CACHE_HOME") { File.join(Dir.home, ".cache") }, "aethor", "sandbox")
      end
    end
  end

  # @param root [String] the aethor checkout
  # @param home [String] the sandbox directory
  # @param io [IO]
  # @param runner [#capture, #stream]
  def initialize(root:, home: self.class.default_home, io: $stdout, runner: Runner)
    @layout = Layout.new(home: File.expand_path(home))
    @io = io
    @runner = runner
    @installer = Installer.new(root: File.expand_path(root), layout: @layout, runner:, reporter: method(:say))
  end

  # Builds the gem from the checkout and installs it in the sandbox.
  #
  # @return [void]
  # @raise [Error] when the gem cannot be built or installed
  def build
    @installer.install(env)
    say("ok", "aethor #{Aethor::VERSION} installed: bin/sandbox shell to use it")
  end

  # {#build} after removing the installed gems, dependencies included (+build --reset+).
  #
  # @return [void]
  # @raise [Error] when the gem cannot be built or installed
  def rebuild
    remove(@layout.gems)
    build
  end

  # @return [Hash{String => String}] the variables that make the sandbox install the one that runs
  def env
    @env ||= gem_env.merge(MachineDirs.env(@runner), xdg_env)
  end

  # @return [String] the sandbox workspace directory (created when missing)
  def workspace
    @layout.workspace.tap { |directory| FileUtils.mkdir_p(directory) }
  end

  # The directory and environment of a shell in the sandbox workspace.
  #
  # @return [Array(String, Hash{String => String})]
  # @raise [Error] when the gem is not installed in the sandbox yet
  def shell
    raise Error, "aethor is not installed in the sandbox: run bin/sandbox build" unless installed?

    directory = workspace
    [directory, env.merge("AETHOR_SANDBOX_SHELL" => directory)]
  end

  # Stops and removes the workspace stack (+aethor implode --force+), then removes the workspace
  # and the sandbox XDG directories. The installed gems stay.
  #
  # @return [void]
  def reset
    layout = @layout
    implode
    remove(layout.workspace, *XDG_KINDS.map { |kind| layout.xdg(kind) })
  end

  # {#reset}, then removes the whole sandbox, installed gems included.
  #
  # @return [void]
  def clean
    implode
    remove(@layout.home)
  end

  private

  def installed? = File.executable?(@layout.executable)

  def gem_env
    gems = @layout.gems
    {
      "GEM_HOME" => gems,
      "GEM_PATH" => [gems, *Gem.path].join(File::PATH_SEPARATOR),
      "PATH" => [File.join(gems, "bin"), ENV.fetch("PATH", "")].join(File::PATH_SEPARATOR),
    }
  end

  def xdg_env
    layout = @layout
    XDG_KINDS.to_h { |kind| ["XDG_#{kind.upcase}_HOME", layout.xdg(kind)] }
  end

  def implode
    layout = @layout
    return unless layout.seeded? && installed?

    say("run", "aethor implode --force")
    @runner.stream(layout.executable, "implode", "--force", chdir: layout.workspace, env:)
  end

  def remove(*paths)
    paths.each do |path|
      FileUtils.rm_rf(path)
      say("remove", path)
    end
  end

  def say(status, message)
    @io.puts(format("%<status>-6s %<message>s", status:, message:))
  end
end

# Where an {AethorSandbox} keeps the built gem, the installed gems, the workspace and the XDG
# directories.
class AethorSandbox::Layout
  # @return [String]
  def gems = File.join(home, "gems")

  # @return [String]
  def workspace = File.join(home, "workspace")

  # @return [String]
  def executable = File.join(gems, "bin", "aethor")

  # @param kind [String] +state+, +data+ or +cache+
  # @return [String]
  def xdg(kind) = File.join(home, "xdg", kind)

  # @return [Boolean] whether the workspace holds a seeded pack
  def seeded? = File.directory?(File.join(workspace, ".aethor"))
end

# Runs commands outside the Bundler environment of the checkout (+rake+ runs under it).
module AethorSandbox::Runner
  class << self
    # @return [AethorSandbox::Result] success and the combined output
    def capture(*argv, chdir:, env: {})
      unbundled do
        output, status = Open3.capture2e(env, *argv, chdir:)
        AethorSandbox::Result.new(success: status.success?, output:)
      end
    end

    # @return [Boolean] whether the command succeeded, with its output on the terminal
    def stream(*argv, chdir:, env: {})
      unbundled { system(env, *argv, chdir:) == true }
    end

    private

    def unbundled(&)
      defined?(Bundler) ? Bundler.with_unbundled_env(&) : yield
    end
  end
end

# Directories of tools aethor drives that would otherwise follow the sandbox XDG variables. They
# are pinned to the machine's own, so mise does not reinstall every runtime and mkcert does not
# create a second local CA.
module AethorSandbox::MachineDirs
  MISE = {
    "MISE_DATA_DIR" => ["XDG_DATA_HOME", ".local/share"],
    "MISE_STATE_DIR" => ["XDG_STATE_HOME", ".local/state"],
  }.freeze

  class << self
    # @param runner [#capture]
    # @return [Hash{String => String}]
    def env(runner)
      MISE.to_h { |name, (variable, default)| [name, mise_dir(name, variable, default)] }.merge(caroot(runner))
    end

    private

    def mise_dir(name, variable, default)
      ENV.fetch(name) { File.join(ENV.fetch(variable) { File.join(Dir.home, default) }, "mise") }
    end

    def caroot(runner)
      result = runner.capture("mkcert", "-CAROOT", chdir: Dir.home)
      result.success ? { "CAROOT" => result.output.strip } : {}
    rescue SystemCallError
      {}
    end
  end
end

# The checkouts that the +Gemfile+ of a checkout declares with +path:+ (+gem "name", path: "../dir"+),
# dependencies first, each one once. They build before the gem that needs them, so the build works while
# they are not published.
class AethorSandbox::LocalGems
  PATH_GEM = /^\s*gem\s+["'][^"']+["'].*\bpath:\s*["']([^"']+)["']/

  class << self
    # @param directory [String] a checkout
    # @return [Array<String>] the directories its Gemfile declares with +path:+
    def declared(directory)
      gemfile = File.join(directory, "Gemfile")
      return [] unless File.file?(gemfile)

      File.read(gemfile).scan(PATH_GEM).flatten.map { |relative| File.expand_path(relative, directory) }
    end
  end

  # @param root [String] a checkout
  def initialize(root)
    @root = root
    @found = []
  end

  # @return [Array<String>] the directories of the local dependencies of the checkout, deepest first
  def checkouts
    visit(@root)
    @found
  end

  private

  def visit(directory)
    self.class.declared(directory).each do |path|
      next if @found.include?(path)

      visit(path)
      @found << path
    end
  end
end

# Builds the gem from the checkout, after the local gems it depends on, and installs them in the sandbox gems.
class AethorSandbox::Installer
  # @param root [String] the aethor checkout
  # @param layout [AethorSandbox::Layout]
  # @param runner [#capture]
  # @param reporter [#call] receives a status and a message
  def initialize(root:, layout:, runner:, reporter:)
    @root = root
    @layout = layout
    @runner = runner
    @reporter = reporter
  end

  # @param env [Hash{String => String}] the sandbox environment
  # @return [void]
  # @raise [AethorSandbox::Error] when a gem cannot be built or installed
  def install(env)
    warn_stale_manifest
    [*AethorSandbox::LocalGems.new(@root).checkouts, @root].each { |directory| install_checkout(directory, env) }
  end

  private

  def install_checkout(directory, env)
    package = build(directory)
    @reporter.call("run", "gem install #{File.basename(package)} (#{@layout.gems})")
    gem_command(["install", package, "--no-document", "--silent"], env, directory)
  end

  def build(directory)
    gemspec = gemspec_of(directory)
    package = package_of(gemspec)
    @reporter.call("run", "gem build #{File.basename(package)}")
    gem_command(["build", File.basename(gemspec), "--silent", "--output", package], {}, directory)
    package
  end

  def gemspec_of(directory)
    Dir.glob(File.join(directory, "*.gemspec")).min || raise(AethorSandbox::Error, "no gemspec in #{directory}")
  end

  def package_of(gemspec)
    home = @layout.home
    FileUtils.mkdir_p(home)
    File.join(home, "#{Gem::Specification.load(gemspec).full_name}.gem")
  end

  # The gem ships the files MANIFEST lists: a new file missing from it does not ship.
  def warn_stale_manifest
    return if @runner.capture(RbConfig.ruby, "script/generate_manifest", "--check", chdir: @root).success

    @reporter.call("warn", "MANIFEST is out of date: run script/generate_manifest, or new files do not ship")
  end

  def gem_command(args, env, directory)
    result = @runner.capture(RbConfig.ruby, "-S", "gem", *args, chdir: directory, env:)
    raise AethorSandbox::Error, "gem #{args.first} failed\n#{result.output}" unless result.success
  end
end
