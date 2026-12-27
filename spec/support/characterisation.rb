# frozen_string_literal: true

require "digest"
require "fileutils"
require "stringio"
require "tmpdir"

# Fixtures that pin what users and extension gems can see, so a restructure cannot change it by accident.
#
# A fixture lives in +spec/fixtures/characterisation/+. To accept a deliberate change, run the
# characterisation spec with +UPDATE_CHARACTERISATION=1+ and review the diff of the fixtures.
module Characterisation
  DIRECTORY = File.join(REPO_ROOT, "spec", "fixtures", "characterisation")
  UPDATE_ENV = "UPDATE_CHARACTERISATION"
  # Thor wraps help text to the terminal, so the width is fixed: the fixtures must not depend on the window.
  HELP_WIDTH = { "THOR_COLUMNS" => "80" }.freeze

  class << self
    # @param name [String] fixture path under the characterisation directory
    # @param actual [String] what the code produced
    # @return [String] the stored fixture; with +UPDATE_CHARACTERISATION+ set, +actual+ is stored first
    def expected(name, actual)
      path = File.join(DIRECTORY, name)
      store(path, actual) if ENV.key?(UPDATE_ENV)
      File.read(path)
    end

    # Runs the command line in-process, at {HELP_WIDTH} columns, and returns what it printed.
    #
    # @param argv [Array<String>]
    # @return [String]
    def run_cli(*argv)
      CommunitySpecHelpers::EnvScope.new.with(HELP_WIDTH) do
        capture_stdout do
          Aethor::Boot::Entry.start(argv)
        rescue SystemExit
          nil
        end
      end
    end

    private

    def capture_stdout
      previous = $stdout
      $stdout = StringIO.new
      yield
      $stdout.string
    ensure
      $stdout = previous
    end

    def store(path, content)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, content)
    end
  end

  # The steps of `aethor init` stubbed with what they print on a first run with two services, so the
  # phases, the presenter and the close run for real without a machine to change.
  module InitRun
    # Step class name under Interactors::Steps => what it says and sets.
    STEPS = {
      "Workspace::WriteHostDefaults" => ->(context) {},
      "Workspace::Prepare" => ->(context) {},
      "Workspace::WriteDefaults" => ->(context) {},
      "Profile::Select" => ->(context) { context.shell.say_status(:ok, "Switched to profile default", :green) },
      "Workstation::PackageManager" => ->(context) {},
      "Workstation::InstallTools" => lambda do |context|
        context.tools_installed = 1
        context.shell.say_status(:system, "Installing 1 missing tool...", :cyan)
        context.shell.say_status(:ok, "Installing mkcert... installed.", :green)
      end,
      "Workspace::Lock" => ->(context) { context.shell.say_status(:ok, "Refreshed aethor.lock", :green) },
      "Repositories::CloneRepos" => lambda do |context|
        context.shell.say_status(:setup, "Cloning 2 missing repos...", :cyan)
        context.shell.say_status(:ok, "Cloning acme/cart... cloned into cart/", :green)
        context.shell.say_status(:ok, "Cloning acme/pay... cloned into pay/", :green)
      end,
      "Repositories::AuditWorkspaceRepos" => ->(context) { context.service_names = %w[cart pay] },
      "Workstation::Bootstrap::Consent" => ->(context) {},
      "Stack::SoftStart" => lambda do |context|
        context.shell.say_status(:ok, "Starting the platform stack... started.", :green)
        context.stack_ready = true
      end,
      "Workstation::Bootstrap::Gate" => lambda do |context|
        context.initialize_projects = true
        context.link_skills = true
      end,
      "Repositories::InitializeProjects" => ->(context) do
        context.shell.say_status(:ok, "Initializing cart... initialized.", :green)
      end,
      "Repositories::LinkSkills" => ->(context) do
        context.shell.say_status(:ok, "Linked .agents/skills in cart", :green)
      end,
      "Workstation::Bootstrap::Persist" => ->(context) {},
    }.freeze

    class << self
      # @param example [RSpec::Core::ExampleGroup] the running example, for +allow+
      # @return [void]
      def stub_steps(example)
        STEPS.each { |name, body| stub(example, name, &body) }
      end

      # Replaces one step: +name+ is the last part of its class name (+:SoftStart+).
      #
      # @param example [RSpec::Core::ExampleGroup]
      # @param name [Symbol]
      # @yieldparam context [Interactor::Context]
      # @return [void]
      def stub_step(example, name, &)
        stub(example, STEPS.keys.find { |key| key.end_with?("::#{name}") }, &)
      end

      private

      def stub(example, name)
        step = Aethor::Interactors::Steps.const_get(name)
        example.allow(step).to example.receive(:call!) { |context| yield(context) }
      end
    end
  end

  # A product root holding the sample pack and one Rails-shaped application, rendered with the real
  # engine, so the Compose file, the observability config and the apps portal are the real ones.
  class RenderedPack
    APP_FILES = %w[
      .ruby-version
      config/application.rb
      Dockerfile.dev
      Gemfile
    ].freeze

    # @param root [String] an empty directory
    def initialize(root)
      @root = root
      @compose = nil
    end

    # Renders the sample pack without TLS provisioning.
    #
    # @return [self]
    def render
      FileUtils.cp_r(Aethor::Pipeline::Pack::Initializer.example_root, File.join(@root, ".aethor"))
      write_application
      @compose = render_compose
      self
    end

    # @return [String] the Compose document, with the temporary root replaced by +<root>+
    def compose
      @compose.gsub(@root, "<root>")
    end

    # @param relative [String] path under render/
    # @return [String] the file with the temporary root replaced by +<root>+
    def text(relative)
      File.read(File.join(@root, "render", relative)).gsub(@root, "<root>")
    end

    # @return [Hash{String => String}] SHA-256 of the Compose document and of every rendered file
    def digests
      files = Dir[File.join(@root, "render", "**", "*")].select { |path| File.file?(path) }.sort
      rendered = files.to_h { |path| [path.delete_prefix("#{@root}/render/"), digest(File.binread(path))] }
      { "platform.compose.yml" => digest(@compose.b) }.merge(rendered)
    end

    private

    def render_compose
      Aethor::Pipeline::ProductRoot.allow_temp_root do
        Aethor::Pipeline::ProductRoot.with_explicit(@root) do
          Aethor::Pipeline::Rendering::Engine.render_defaults(tls: :skip).content
        end
      end
    end

    def write_application
      APP_FILES.each do |relative|
        path = File.join(@root, "app", relative)
        FileUtils.mkdir_p(File.dirname(path))
        File.write(path, "3.4.1\n")
      end
    end

    def digest(bytes)
      Digest::SHA256.hexdigest(bytes.gsub(@root.b, "<root>".b))
    end
  end
end
