# frozen_string_literal: true

require "aethor/extensions/services"

RSpec.describe Aethor::Extensions::Services do
  context "with a seeded pack" do
    include_context "with a seeded pack"

    let(:services) { described_class.for(root) }
    let(:cart) { services.find { |service| service.name == "cart" } }
    let(:cart_path) { File.join(File.expand_path(root), "cart") }

    let(:listing) do
      lambda do |*versions|
        { "versions" => versions.map { |name| { "name" => name, "openapi" => "/api-docs/#{name}/swagger.yaml" } } }
      end
    end

    def declare_services(*names)
      entries = names.to_h { |name| [name, { "repository" => { "remote" => "git@github.com:example/#{name}.git" } }] }
      workspace = {
        "apiVersion" => "aethorframework.org/v1alpha1",
        "kind" => "Workspace",
        "metadata" => { "name" => "sample" },
        "services" => entries,
      }
      File.write(File.join(pack_dir, "workspace.yml"), workspace.to_yaml)
    end

    def clone_cart(api: {}, metadata: {}, documents: [])
      FileUtils.mkdir_p(cart_path)
      write_manifest(api:, metadata:)
      documents.each { |version| write_document(version) }
    end

    def write_manifest(api:, metadata:)
      manifest = {
        "apiVersion" => "aethorframework.org/v1",
        "kind" => "Service",
        "metadata" => { "name" => "cart", **metadata },
        "spec" => { "runtime" => "rails", "api" => api },
      }
      File.write(File.join(cart_path, "aethor.yml"), manifest.to_yaml)
    end

    def write_document(version)
      FileUtils.mkdir_p(File.join(cart_path, "swagger", version))
      File.write(File.join(cart_path, "swagger", version, "swagger.yaml"), "openapi: 3.0.3\n")
    end

    around do |example|
      CommunitySpecHelpers::EnvScope.new.with("AETHOR_ALLOW_TEMP_PRODUCT_ROOT" => "1") { example.run }
    end

    before do
      declare_services("pay", "cart", "stock")
    end

    describe ".for" do
      it "lists the services in the order of workspace.yml" do
        expect(services.map(&:name)).to eq(%w[pay cart stock])
      end

      it "gives the path of each checkout" do
        expect(cart.path).to eq(cart_path)
      end

      it "marks a service that is not cloned as absent" do
        expect(cart).not_to be_present
      end

      it "gives no version to a service that is not cloned" do
        expect(cart.api_versions).to be_empty
      end

      it "names a service after its key when nothing else names it" do
        expect(cart.display_name).to eq("cart")
      end

      it "marks a cloned service as present" do
        clone_cart
        expect(cart).to be_present
      end

      it "reads the display name and description of the manifest" do
        clone_cart(metadata: { "displayName" => "Cart", "description" => "Carts." })
        expect(cart).to have_attributes(display_name: "Cart", description: "Carts.")
      end

      it "lists the versions the manifest declares" do
        clone_cart(api: listing.call("v1", "v2"), documents: %w[v1 v2])
        expect(cart.api_versions.map(&:name)).to eq(%w[v1 v2])
      end

      it "gives the absolute path of the document of a version" do
        clone_cart(api: listing.call("v1"), documents: %w[v1])
        expect(cart.api_versions.first.document).to eq(File.join(cart_path, "swagger/v1/swagger.yaml"))
      end

      it "gives no document to a declared version the checkout does not have" do
        clone_cart(api: listing.call("v1", "v2"), documents: %w[v1])
        expect(cart.api_versions.map(&:document)).to match([a_string_ending_with("v1/swagger.yaml"), nil])
      end

      it "reads the one version that openapi names" do
        clone_cart(api: { "openapi" => "/api-docs/v2/swagger.yaml" }, documents: %w[v2])
        expect(cart.api_versions.map(&:name)).to eq(%w[v2])
      end

      it "finds the versions by their folders when the manifest declares none" do
        clone_cart(documents: %w[v1 v10 v2])
        expect(cart.api_versions.map(&:name)).to eq(%w[v1 v2 v10])
      end

      it "marks a service without aethor.yml as valid" do
        FileUtils.mkdir_p(cart_path)
        expect(cart).to be_valid
      end

      it "marks a manifest with errors as not valid" do
        FileUtils.mkdir_p(cart_path)
        File.write(File.join(cart_path, "aethor.yml"), "apiVersion: [\n")
        expect(cart).not_to be_valid
      end

      it "gives the errors of a manifest that is not valid" do
        FileUtils.mkdir_p(cart_path)
        File.write(File.join(cart_path, "aethor.yml"), "apiVersion: [\n")
        expect(cart.errors).not_to be_empty
      end

      it "leaves out the services that services.skip names" do
        local = File.join(pack_dir, "local.yml")
        File.write(local, "#{File.read(local)}services:\n  skip: [pay]\n")
        expect(services.map(&:name)).to eq(%w[cart stock])
      end

      it "does not change the current product root" do
        Aethor::Pipeline::ProductRoot.with_explicit(Dir.mktmpdir("other-root")) do
          expect { services }.not_to change(Aethor::Pipeline::ProductRoot, :current)
        end
      end

      it "raises when the directory is not a pack" do
        expect { described_class.for(Dir.mktmpdir("no-pack")) }.to raise_error(Aethor::Pipeline::Pack::ValidationError)
      end
    end
  end

  describe ".for and the installation binding" do
    let(:kit) { CommunitySpecHelpers::Kit.new }
    let(:primary) { kit.durable_roots.create(kit.sandbox, "primary") }
    let(:secondary) { kit.durable_roots.create(kit.sandbox, "secondary") }
    let(:state_path) { Aethor::Workspace::Binding::InstallationState.state_path }

    def seed_roots
      Aethor::Pipeline::Pack::Initializer.call(primary)
      kit.pack_copier.call(primary, secondary)
    end

    around do |example|
      kit.isolated_state.call { example.run }
    end

    context "with the binding on" do
      before do
        seed_roots
      end

      it "reads the services of the bound root" do
        expect(described_class.for(primary).map(&:name)).to eq(%w[app])
      end

      it "refuses a durable root other than the bound one" do
        expect { described_class.for(secondary) }.to raise_error(
          Aethor::Workspace::Binding::InstallationError,
          CommunitySpecHelpers::BoundPattern.new(primary).to_regexp
        )
      end
    end

    context "with the binding policy off" do
      before do
        Aethor::Extensions.register("policy-off") { |extension| extension.policy(:installation_binding, false) }
        seed_roots
      end

      around do |example|
        kit.extensions_reset.call { example.run }
      end

      it "reads the services of any durable root" do
        expect(described_class.for(secondary).map(&:name)).to eq(%w[app])
      end

      it "writes no installation state" do
        described_class.for(secondary)
        expect(File).not_to exist(state_path)
      end
    end
  end
end
