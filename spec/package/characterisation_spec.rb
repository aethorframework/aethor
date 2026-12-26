# frozen_string_literal: true

require "yaml"

# Pins what users and extension gems can see: the help text of every command, what the sample pack
# renders, what the doctor reports, and the extension API. A restructure changes none of it.
# Accept a deliberate change with UPDATE_CHARACTERISATION=1 and review the fixture diff.
RSpec.describe Characterisation do
  include_context "with an isolated state home"

  describe "help" do
    it "lists the commands" do
      actual = described_class.run_cli("help")
      expect(actual).to eq(described_class.expected("help/index.txt", actual))
    end

    it "has twenty-one commands" do
      expect(Aethor::Cli::PublicContract::DISPLAY_ORDER.values.flatten.size).to eq(21)
    end

    Aethor::Cli::PublicContract::DISPLAY_ORDER.values.flatten.each do |verb|
      it "describes #{verb}" do
        actual = described_class.run_cli("help", verb)
        expect(actual).to eq(described_class.expected("help/#{verb}.txt", actual))
      end

      # A screen: a one-line summary, at most three lines at 80 columns on what it does, then examples.
      context "with the help of #{verb}" do
        let(:paragraphs) { described_class.run_cli("help", verb).split("\n\n") }

        it "has a one-line summary" do
          expect(Aethor::Cli::Commands::Root::Help.description_for(verb)).not_to include("\n")
        end

        it "describes it in at most three lines" do
          expect(paragraphs.fetch(1).lines.size).to be <= 3
        end

        it "follows with its examples, one per line" do
          expect(paragraphs.fetch(2)).to match(/\AExamples:\n(  aethor #{Regexp.escape(verb)}\b[^\n]*\n?)+\z/)
        end
      end
    end
  end

  describe "the sample pack" do
    let(:root) { Dir.mktmpdir("aethor-characterisation-") }
    let(:rendered) { described_class::RenderedPack.new(root).render }

    # The renderer points Traefik at the socket of the active Docker context, which differs per machine
    # (Docker Desktop on macOS, a rootless setup on Linux). Without a context it keeps /var/run/docker.sock.
    before do
      no_context = Aethor::Support::ProcessRunner::CaptureResult.new(success: false, stdout: "", stderr: "")
      allow(Aethor::Support::ProcessRunner).to receive(:capture).and_call_original
      allow(Aethor::Support::ProcessRunner)
        .to receive(:capture)
        .with("docker", "context", "inspect", "--format", "{{json .}}")
        .and_return(no_context)
    end

    after do
      FileUtils.remove_entry(root)
    end

    it "renders the Compose file" do
      actual = rendered.compose
      expect(actual).to eq(described_class.expected("render/platform.compose.yml", actual))
    end

    it "renders the Prometheus configuration" do
      actual = rendered.text("observability/prometheus.yml")
      expect(actual).to eq(described_class.expected("render/prometheus.yml", actual))
    end

    it "renders the same files, byte for byte" do
      actual = YAML.dump(rendered.digests)
      expect(actual).to eq(described_class.expected("render/digests.yml", actual))
    end
  end

  describe "the doctor" do
    let(:root) { Dir.mktmpdir("aethor-characterisation-") }

    let(:findings) do
      FileUtils.cp_r(Aethor::Pipeline::Pack::Initializer.example_root, File.join(root, ".aethor"))
      Aethor::Pipeline::ProductRoot.allow_temp_root do
        Aethor::Pipeline::ProductRoot.with_explicit(root) do
          Aethor::Pipeline::Doctor::Engine.new.run.findings
        end
      end
    end

    after do
      FileUtils.remove_entry(root)
    end

    it "runs the same checks in the same order" do
      actual = YAML.dump(findings.map { |finding| finding.id.to_s })
      expect(actual).to eq(described_class.expected("doctor/checks.yml", actual))
    end

    # The workstation, the trusted CA and the container engine depend on the machine running the suite.
    it "reports the same result for the checks that do not depend on the machine" do
      stable = findings.reject { |finding| %i[workstation tls_ca runtime].include?(finding.id) }
      actual = YAML.dump(stable.to_h { |finding| [finding.id.to_s, [finding.status.to_s, finding.message]] })
      expect(actual).to eq(described_class.expected("doctor/findings.yml", actual))
    end
  end

  # The steps are stubbed with what they print on a first run with two services; the phases, the
  # presenter and the close are real.
  describe "the init output" do
    let(:shell) { RecordingShell.new }
    let(:verbose) { false }

    let(:output) do
      Aethor::Interactors::Commands::Workspace::Init.call(shell:, options: { verbose: })
      shell.output
    end

    before do
      allow(IO).to receive(:console).and_return(nil)
      allow(Aethor::Support::Locale::Active).to receive(:ensure_for_init!)
      allow(AethorKit::Logo).to receive(:lines).and_return([])
      allow(Aethor::Pipeline::ProductRoot).to receive(:current).and_return(Pathname("/work/acme"))
      allow(Aethor::Pipeline::Pack::ActiveProfile).to receive(:local_name).and_return("default")
      allow(Aethor::Pipeline::Runtime::PlatformStack).to receive(:running?).and_return(false)
      allow(Aethor::Pipeline::Rendering::WorkspaceApps::AppsPortal)
        .to receive_messages(enabled?: true, url: "https://apps.acme.localhost")
      allow(Aethor::Pipeline::Resolution::Engine).to receive(:resolve_defaults).and_return(
        instance_double(
          Aethor::Pipeline::Resolution::ResolvedDefinition,
          modules: [Aethor::Adapters::Registry.default_adapter(:ingress).module_name],
        ),
      )
      repos = %w[cart pay].map do |name|
        instance_double(Aethor::Config::Entries::Repository, directory_name: name, present?: true)
      end
      allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive(:entries).and_return(repos)
      allow(Aethor::Config::PackSources).to receive(:declared_skipped_services).and_return([])
      allow(Aethor::Workspace::Apps::ProjectInitializer).to receive(:present_entries).and_return(repos)
      Characterisation::InitRun.stub_steps(self)
    end

    it "prints one line per phase, the apps portal and the next steps" do
      expect(output).to eq(described_class.expected("init/first_run.txt", output))
    end

    it "lists the warnings of a phase under its line" do
      Characterisation::InitRun.stub_step(self, :AuditWorkspaceRepos) do |context|
        context.service_names = %w[cart pay]
        context.shell.say_status(:warn, "pay is missing a Dockerfile", :yellow)
      end
      expect(output).to eq(described_class.expected("init/warning.txt", output))
    end

    it "prints what the failing phase said, and stops" do
      Characterisation::InitRun.stub_step(self, :SoftStart) do |context|
        context.shell.say_status(:error, "Starting the platform stack... failed.", :red)
        context.fail!(error: "the stack did not start", reported: true)
      end
      expect(output).to eq(described_class.expected("init/failing.txt", output))
    end

    context "with -v" do
      let(:verbose) { true }

      it "prints each phase and what its steps said" do
        expect(output).to eq(described_class.expected("init/verbose.txt", output))
      end
    end
  end

  describe "the extension API" do
    let(:registration_methods) do
      extension = Aethor::Extensions::Extension
      (extension.ancestors - Object.ancestors).flat_map { |owner| owner.public_instance_methods(false) }.uniq
    end

    let(:surface) do
      {
        "registration" => registration_methods.map(&:to_s).sort,
        "adapter_kinds" => Aethor::Extensions::Extension::ADAPTER_KINDS.map(&:to_s),
        "module" => Aethor::Extensions.singleton_class.public_instance_methods(false).map(&:to_s).sort,
        "configuration_kind" => Aethor::Extensions::ConfigurationKind.members.map(&:to_s),
      }
    end

    it "keeps the registration surface" do
      actual = YAML.dump(surface)
      expect(actual).to eq(described_class.expected("extensions/surface.yml", actual))
    end
  end
end
