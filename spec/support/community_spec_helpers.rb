# frozen_string_literal: true

require "fileutils"
require "json"
require "tmpdir"

# Shared fixture helpers for Community boot/CLI specs. Each helper is an
# object that holds the data it works on, so specs stay free of
# instance-state-free helper methods.
module CommunitySpecHelpers
  # Temporarily overrides environment variables and restores the originals.
  class EnvScope
    def initialize(env = ENV)
      @env = env
    end

    def value(key)
      @env.fetch(key)
    end

    def with(overrides)
      previous = overrides.to_h { |key, _| [key, @env.fetch(key, nil)] }
      assign(overrides)
      yield
    ensure
      assign(previous)
    end

    private

    def assign(values)
      values.each do |key, value|
        next @env.delete(key) unless value

        @env[key] = value
      end
    end
  end

  # Runs a block inside a throwaway HOME and XDG_STATE_HOME sandbox.
  class IsolatedState
    def initialize(base_name, env_scope: EnvScope.new)
      @base = File.join(REPO_ROOT, "tmp", base_name)
      @prefix = "#{base_name.split("-").first}-"
      @env_scope = env_scope
    end

    def call(&block)
      FileUtils.mkdir_p(@base)
      Dir.mktmpdir(@prefix, @base) { |sandbox| within(sandbox, &block) }
    end

    private

    def within(sandbox)
      home = File.join(sandbox, "home")
      state = File.join(sandbox, "state")
      FileUtils.mkdir_p([home, state])
      @env_scope.with("HOME" => home, "XDG_STATE_HOME" => state) { yield sandbox }
    end
  end

  # Creates named directories below a sandbox.
  class DurableRoots
    def initialize(directory = "workspaces")
      @directory = directory
    end

    def create(sandbox, name)
      File.join(sandbox, @directory, name).tap { |path| FileUtils.mkdir_p(path) }
    end
  end

  # Yields a temporary directory that ProductRoot accepts as an explicit root.
  class TempRoots
    def initialize(prefix)
      @prefix = prefix
    end

    def call
      Dir.mktmpdir(@prefix) do |root|
        Aethor::Pipeline::ProductRoot.allow_temp_root { yield root }
      end
    end
  end

  # Gives a block an empty, open extension registry and restores a sealed empty one afterwards.
  class ExtensionsReset
    NONE = -> { [] }

    def initialize(extensions = Aethor::Extensions)
      @extensions = extensions
    end

    def call
      @extensions.reset!
      yield
    ensure
      restore
    end

    private

    def restore
      @extensions.reset!
      @extensions.load!(discovery: NONE)
    end
  end

  # Copies the .aethor pack directory from one root into another.
  class PackCopier
    def initialize(directory = ".aethor")
      @directory = directory
    end

    def call(source, destination)
      target = File.join(destination, @directory)
      FileUtils.rm_rf(target)
      FileUtils.cp_r(File.join(source, @directory), target)
    end
  end

  # Writes a set of relative file paths (below .aethor) into a ProductRoot.
  class PackFiles
    def initialize(files)
      @files = files
    end

    def write(root)
      @files.each do |relative, content|
        path = File.join(root, ".aethor", relative)
        FileUtils.mkdir_p(File.dirname(path))
        File.write(path, content)
      end
    end
  end

  # Start line shared by forked workers: they block until the parent opens it.
  class StartGate
    def initialize
      @reader, @writer = IO.pipe
    end

    def wait
      @writer.close
      @reader.read
    end

    def open
      @writer.close
      @reader.close
    end
  end

  # Handle on a forked worker and the pipe it reports its outcome through.
  class Worker
    def initialize(pid, reader)
      @pid = pid
      @reader = reader
    end

    def collect
      status, detail = JSON.parse(@reader.read)
      Process.wait(@pid)
      @reader.close
      [status.to_sym, detail]
    end
  end

  # Runs one action per root in separate processes released at the same
  # moment, and reports each outcome as [status, detail].
  class ForkedRace
    def initialize(error_class, &action)
      @error_class = error_class
      @action = action
    end

    def run(roots)
      gate = StartGate.new
      workers = roots.map { |root| spawn_worker(root, gate) }
      gate.open
      workers.map(&:collect)
    end

    private

    def spawn_worker(root, gate)
      reader, writer = IO.pipe
      pid = Process.fork { work(root, gate, writer) }
      writer.close
      Worker.new(pid, reader)
    end

    def work(root, gate, writer)
      gate.wait
      writer.write(JSON.generate(attempt(root)))
    ensure
      writer.close
      exit!(0)
    end

    def attempt(root)
      @action.call(root)
      ["ok", File.realpath(root)]
    rescue @error_class => error
      ["error", error.message]
    end
  end

  # Isolated HOME/XDG sandbox that also hands out named durable roots and can
  # point AETHOR_PRODUCT_ROOT at one of them.
  class RootSandbox
    def initialize(base_name)
      @env_scope = EnvScope.new
      @isolated_state = IsolatedState.new(base_name, env_scope: @env_scope)
      @durable_roots = DurableRoots.new
      @path = nil
    end

    def call
      @isolated_state.call do |path|
        @path = path
        yield
      end
    end

    def root(name)
      @durable_roots.create(@path, name)
    end

    def activate(name, &block)
      @env_scope.with({ "AETHOR_PRODUCT_ROOT" => root(name) }, &block)
    end
  end

  # Matches the InstallationError message for a root that is already bound.
  class BoundPattern
    def initialize(root)
      @root = root
    end

    def to_regexp
      /bound to ProductRoot #{Regexp.escape(File.realpath(@root))}/
    end
  end

  # Builds the pack copier for one pack layout.
  class PackKit
    attr_reader :durable_roots, :extensions_reset

    def initialize(directory = ".aethor")
      @directory = directory
      @extensions_reset = ExtensionsReset.new
      @durable_roots = DurableRoots.new
    end

    def pack_copier
      PackCopier.new(@directory)
    end
  end

  # Bundles the helpers a spec group needs behind one memoized object.
  class Kit
    attr_reader :env_scope

    def initialize(state_name: "community-installation-specs", temp_prefix: "aethor-community-temp-")
      @state_name = state_name
      @temp_prefix = temp_prefix
      @env_scope = EnvScope.new
      @pack_kit = PackKit.new
    end

    def durable_roots
      @pack_kit.durable_roots
    end

    def product_root
      Aethor::Pipeline::ProductRoot
    end

    def isolated_state
      IsolatedState.new(@state_name, env_scope: @env_scope)
    end

    def temp_roots
      TempRoots.new(@temp_prefix)
    end

    def pack_copier
      @pack_kit.pack_copier
    end

    def extensions_reset
      @pack_kit.extensions_reset
    end

    def sandbox
      File.dirname(@env_scope.value("HOME"))
    end
  end
end
