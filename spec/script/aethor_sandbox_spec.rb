# frozen_string_literal: true

require "stringio"
require "tmpdir"
require_relative "../../script/sandbox"

# Records the commands an {AethorSandbox} runs instead of running them.
class FakeSandboxRunner
  attr_reader :commands

  def initialize(failing: [])
    @failing = failing
    @commands = []
  end

  def capture(*argv, chdir:, env: {})
    @commands << [argv, chdir, env]
    success = @failing.none? { |part| argv.include?(part) }
    AethorSandbox::Result.new(success:, output: argv.include?("-CAROOT") ? "/ca\n" : "boom")
  end

  def stream(*argv, chdir:, env: {})
    @commands << [argv, chdir, env]
    true
  end

  def installed_packages
    @commands.filter_map do |command|
      case command
      in [[_, _, _, "install", package, *], *] then File.basename(package)
      else nil
      end
    end
  end

  def ran?(part)
    @commands.any? { |argv, _chdir, _env| argv.include?(part) }
  end
end

# Writes a minimal checkout (a Gemfile and a gemspec) for the local gem specs.
module SandboxGemFixture
  class << self
    def write(directory, name, gemfile)
      FileUtils.mkdir_p(directory)
      File.write(File.join(directory, "Gemfile"), gemfile)
      File.write(File.join(directory, "#{name}.gemspec"), <<~RUBY)
        Gem::Specification.new do |spec|
          spec.name = "#{name}"
          spec.version = "1.2.3"
          spec.summary = spec.authors = "x"
        end
      RUBY
    end
  end
end

RSpec.describe AethorSandbox do
  subject(:sandbox) { described_class.new(root: REPO_ROOT, home:, io:, runner:) }

  let(:home) { File.join(Dir.mktmpdir, "sandbox") }
  let(:io) { StringIO.new }
  let(:runner) { FakeSandboxRunner.new }

  after do
    FileUtils.rm_rf(File.dirname(home))
  end

  describe "#build" do
    it "builds the gem and installs it in the sandbox" do
      sandbox.build
      expect(runner.commands.map { |argv, _, _| argv.drop(2).first(2) }).to include(%w[gem build], %w[gem install])
    end

    it "keeps the installed gems by default" do
      FileUtils.mkdir_p(File.join(home, "gems", "keep"))
      sandbox.build
      expect(File).to exist(File.join(home, "gems", "keep"))
    end

    it "removes the installed gems first on rebuild" do
      FileUtils.mkdir_p(File.join(home, "gems", "stale"))
      sandbox.rebuild
      expect(File).not_to exist(File.join(home, "gems", "stale"))
    end

    it "warns when MANIFEST is out of date, because missing files do not ship" do
      described_class.new(root: REPO_ROOT, home:, io:, runner: FakeSandboxRunner.new(failing: ["--check"])).build
      expect(io.string).to include("MANIFEST is out of date")
    end

    it "fails with the gem output when the build fails" do
      failing = described_class.new(root: REPO_ROOT, home:, io:, runner: FakeSandboxRunner.new(failing: ["build"]))
      expect { failing.build }.to raise_error(described_class::Error, /gem build failed\nboom/)
    end
  end

  describe "#build with a local gem in the Gemfile" do
    before do
      SandboxGemFixture.write(sibling("kit"), "kit-gem", "gem \"nested\", path: \"../nested\"\n")
      SandboxGemFixture.write(sibling("nested"), "nested", "")
      SandboxGemFixture.write(sibling("app"), "app-gem", "gem \"kit-gem\", path: \"../kit\"\n")
      described_class.new(root: sibling("app"), home:, io:, runner:).build
    end

    def sibling(name) = File.join(File.dirname(home), name)

    it "installs the local gems before the checkout, dependencies first" do
      expect(runner.installed_packages).to eq(%w[nested-1.2.3.gem kit-gem-1.2.3.gem app-gem-1.2.3.gem])
    end

    it "builds each gem in its own checkout" do
      expect(runner.commands.select { |argv, _, _| argv.include?("build") }.map { |_, chdir, _| chdir })
        .to eq(%w[nested kit app].map { |name| sibling(name) })
    end
  end

  describe "#shell" do
    it "refuses before the gem is installed" do
      expect { sandbox.shell }.to raise_error(described_class::Error, %r{run bin/sandbox build})
    end

    it "opens in the sandbox workspace once the gem is installed" do
      executable = File.join(home, "gems", "bin", "aethor")
      FileUtils.mkdir_p(File.dirname(executable))
      FileUtils.touch(executable)
      File.chmod(0o755, executable)
      expect(sandbox.shell.first).to eq(File.join(home, "workspace"))
    end
  end

  describe "#env" do
    it "puts the sandbox gems first" do
      expect(sandbox.env).to include("GEM_HOME" => File.join(home, "gems"))
    end

    it "gives aethor its own XDG directories" do
      expect(sandbox.env).to include("XDG_STATE_HOME" => File.join(home, "xdg", "state"))
    end

    it "keeps mise's installs on the machine's directory" do
      expect(sandbox.env["MISE_DATA_DIR"]).to end_with("/mise").and(satisfy { |path| !path.start_with?(home) })
    end

    it "keeps mkcert's local CA" do
      expect(sandbox.env).to include("CAROOT" => "/ca")
    end
  end

  describe "#reset" do
    before do
      FileUtils.mkdir_p([File.join(home, "workspace", ".aethor"), File.join(home, "gems", "bin")])
    end

    it "implodes a seeded workspace first" do
      FileUtils.touch(File.join(home, "gems", "bin", "aethor"))
      File.chmod(0o755, File.join(home, "gems", "bin", "aethor"))
      sandbox.reset
      expect(runner).to be_ran("implode")
    end

    it "removes the workspace and keeps the installed gems" do
      sandbox.reset
      expect([File.exist?(File.join(home, "workspace")), File.exist?(File.join(home, "gems"))]).to eq([false, true])
    end
  end

  it "removes the whole sandbox on clean" do
    FileUtils.mkdir_p(File.join(home, "gems"))
    sandbox.clean
    expect(File.exist?(home)).to be(false)
  end
end
