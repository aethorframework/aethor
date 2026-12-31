# frozen_string_literal: true

require "tmpdir"
require "aethor/boot/community"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::FragmentBuilder do
  describe Aethor::Pipeline::Rendering::WorkspaceApps::ServiceFactory do
    subject(:service) { described_class.build(request) }

    let(:path) { Dir.mktmpdir("service-factory-") }
    let(:identity) { {} }

    let(:request) do
      described_class::Request.new(
        repo_alias: "cart",
        path:,
        workspace_name: "sample",
        network_domain: "sample.localhost",
        credentials: Aethor::Pipeline::Graph::Graph::CredentialsPayload.new(user: "aethor", password: "secret"),
        discovery_enabled: false,
        service_register: false,
        identity:,
        settings: Aethor::Workspace::Apps::ServiceManifest::Settings.defaults,
      )
    end

    before do
      File.write(File.join(path, ".ruby-version"), "ruby-4.0.10\n")
    end

    after do
      FileUtils.remove_entry(path)
    end

    it "injects no name or description when the workspace declares none" do
      expect(service[:environment].keys).not_to include("AETHOR_SERVICE_DISPLAY_NAME", "AETHOR_SERVICE_DESCRIPTION")
    end

    context "when the workspace declares a name and a description" do
      let(:identity) { { display_name: "Cart™", description: "Registration, validation, and formatting." } }

      it "injects them into the environment of the app" do
        expect(service[:environment]).to include(
          "AETHOR_SERVICE_DISPLAY_NAME" => "Cart™",
          "AETHOR_SERVICE_DESCRIPTION" => "Registration, validation, and formatting.",
        )
      end
    end

    it "declares the HTTPS route of the app for the ingress" do
      expect(service[Aethor::Pipeline::Networking::IngressWiring::ROUTE_KEY])
        .to eq(host: "cart.sample.localhost", port: 3000)
    end

    it "is healthy once Rails answers its health route" do
      expect(service.dig(:healthcheck, :test).last).to include("http://localhost:3000/up")
    end

    it "builds with the bare Ruby version" do
      expect(service.dig(:build, :args, :RUBY_VERSION)).to eq("4.0.10")
    end

    it "labels the image with the product root and the workspace name it is built for" do
      allow(Aethor::Pipeline::ProductRoot).to receive(:current).and_return("/work/shop")
      expect(service.dig(:build, :labels)).to eq(
        "org.aethorframework.workspace.root" => "/work/shop",
        "org.aethorframework.workspace.name" => "sample",
      )
    end
  end

  describe "from the aethor.yml of the service" do
    let(:path) { Dir.mktmpdir("service-manifest-") }
    let(:credentials) { Aethor::Pipeline::Graph::Graph::CredentialsPayload.new(user: "aethor", password: "secret") }

    def service(spec_yaml)
      settings = Aethor::Workspace::Apps::ServiceManifest::Settings.from(YAML.safe_load(spec_yaml))
      Aethor::Pipeline::Rendering::WorkspaceApps::ServiceFactory.build(
        Aethor::Pipeline::Rendering::WorkspaceApps::ServiceFactory::Request.new(
          repo_alias: "cart",
          path:,
          workspace_name: "sample",
          network_domain: "sample.localhost",
          credentials:,
          discovery_enabled: false,
          service_register: false,
          identity: {},
          settings:,
        ),
      )
    end

    before do
      File.write(File.join(path, ".ruby-version"), "4.0.10\n")
    end

    after do
      FileUtils.remove_entry(path)
    end

    it "serves on the declared port" do
      expect(service("http: { port: 4000 }")[Aethor::Pipeline::Networking::IngressWiring::ROUTE_KEY])
        .to eq(host: "cart.sample.localhost", port: 4000)
    end

    it "checks the declared health route on the declared port" do
      test = service("http: { port: 4000, health: /healthz }").dig(:healthcheck, :test).last
      expect(test).to include("http://localhost:4000/healthz")
    end

    it "builds the declared image" do
      expect(service("build: { file: Dockerfile.local }").dig(:build, :dockerfile)).to eq("Dockerfile.local")
    end

    it "builds the image of an earlier release's key" do
      expect(service("build: { dockerfile: Dockerfile.local }").dig(:build, :dockerfile)).to eq("Dockerfile.local")
    end

    it "builds the declared stage" do
      expect(service("build: { target: development }").dig(:build, :target)).to eq("development")
    end

    it "builds the last stage by default" do
      expect(service("build: { workdir: /app }")[:build]).not_to have_key(:target)
    end

    it "mounts the checkout at the declared workdir" do
      expect(service("build: { workdir: /app }")[:volumes]).to eq(["#{path}:/app"])
    end

    it "waits for the database by default" do
      expect(service("{}")[:depends_on].keys)
        .to eq([Aethor::Pipeline::Rendering::WorkspaceApps::Schema::Database.service_name.to_sym])
    end

    it "does not wait for a database the service does not have" do
      expect(service("database: { engine: none }")[:depends_on]).to be_empty
    end

    it "gives no DATABASE_URL to a service without a database" do
      expect(service("database: { engine: none }")[:environment]).not_to include("DATABASE_URL")
    end
  end

  describe "a repository whose aethor.yml is invalid" do
    let(:path) { Dir.mktmpdir("service-manifest-") }

    let(:repo) do
      Struct.new(:name, :absolute_path, :present?, :discovery_register?, :identity).new("cart", path, true, false, {})
    end

    before do
      FileUtils.touch(File.join(path, "Gemfile"))
      FileUtils.mkdir_p(File.join(path, "config"))
      FileUtils.touch(File.join(path, "config/application.rb"))
      FileUtils.touch(File.join(path, "Dockerfile.dev"))
      File.write(
        File.join(path, "aethor.yml"),
        "apiVersion: aethorframework.org/v1\nkind: Service\nmetadata: { name: cart }\nspec: { runtime: node }\n",
      )
    end

    after do
      FileUtils.remove_entry(path)
    end

    it "is skipped, with the reason" do
      outcome = Aethor::Pipeline::Rendering::WorkspaceApps::Candidate.evaluate(repo)
      expect(outcome.skip.reason).to start_with("invalid aethor.yml: ")
    end
  end

  describe Aethor::Pipeline::Rendering::WorkspaceApps::Candidate, ".reason" do
    let(:path) { Dir.mktmpdir("service-reason-") }
    let(:present) { true }

    let(:repo) do
      Struct
        .new(:name, :absolute_path, :present?, :discovery_register?, :identity)
        .new("cart", path, present, false, {})
    end

    def rails_checkout
      FileUtils.touch(File.join(path, "Gemfile"))
      FileUtils.mkdir_p(File.join(path, "config"))
      FileUtils.touch(File.join(path, "config/application.rb"))
    end

    after do
      FileUtils.remove_entry(path)
    end

    context "when the checkout is not cloned" do
      let(:present) { false }

      it { expect(described_class.reason(repo)).to eq(:not_cloned) }
    end

    context "when it is not a Rails application" do
      it { expect(described_class.reason(repo)).to eq(:not_rails) }
    end

    context "when its aethor.yml is invalid" do
      before do
        rails_checkout
        data = "apiVersion: aethorframework.org/v1\nkind: Service\nmetadata: { name: cart }\nspec: { runtime: node }\n"
        File.write(File.join(path, "aethor.yml"), data)
      end

      it { expect(described_class.reason(repo)).to eq(:invalid_manifest) }
    end

    context "when it lacks its development image" do
      before do
        rails_checkout
      end

      it { expect(described_class.reason(repo)).to eq(:missing_build_file) }
    end

    context "when it can be rendered" do
      before do
        rails_checkout
        FileUtils.touch(File.join(path, "Dockerfile.dev"))
      end

      it { expect(described_class.reason(repo)).to be_nil }
    end
  end

  describe Aethor::Pipeline::Rendering::WorkspaceApps::ComposeMerge do
    include_context "with a seeded pack"

    let(:site_dir) { Dir.mktmpdir("site-") }
    let(:merged) { { services: {} } }

    let(:context) do
      view = Aethor::Pipeline::Rendering::ComposeContext::ComposeView.new(
        workspace_name: "sample",
        platform_name: "platform",
        profile_name: "default",
        modules: [],
        network_domain: "sample.localhost",
        credentials: nil,
      )
      Struct.new(:view).new(view)
    end

    let(:provider) do
      sites = [Aethor::Extensions::StaticSite.new(name: "docs", subdomain: "docs", directory: site_dir)]
      Class.new { define_method(:entries) { |product_root:| product_root && sites } }.new
    end

    before do
      Aethor::Extensions.register("sites") { |extension| extension.static_sites(provider) }
    end

    around do |example|
      CommunitySpecHelpers::EnvScope.new.with("AETHOR_ALLOW_TEMP_PRODUCT_ROOT" => "1") do
        Aethor::Pipeline::ProductRoot.with_explicit(root) { example.run }
      end
    ensure
      FileUtils.remove_entry(site_dir)
    end

    it "renders the static sites of the extensions even when no workspace app is cloned" do
      described_class.apply(merged, context)
      expect(merged[:services].keys).to eq(%i[aethor_site_docs])
    end
  end
end
