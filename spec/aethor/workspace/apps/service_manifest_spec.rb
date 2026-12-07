# frozen_string_literal: true

require "tmpdir"
require "aethor/workspace/apps/service_manifest"

RSpec.describe Aethor::Workspace::Apps::ServiceManifest do
  let(:path) { Dir.mktmpdir("service-manifest-") }

  def manifest(body)
    File.write(File.join(path, "aethor.yml"), body)
    described_class.read(path)
  end

  after do
    FileUtils.remove_entry(path)
  end

  describe ".read" do
    it "gives a service with no file the defaults" do
      expect(described_class.read(path))
        .to have_attributes(present: false, valid?: true, settings: described_class::Settings.defaults)
    end

    it "reads the minimal manifest" do
      body = "apiVersion: aethorframework.org/v1\nkind: Service\nmetadata:\n  name: orders\nspec:\n  runtime: rails\n"
      expect(manifest(body)).to have_attributes(present: true, valid?: true, errors: [])
    end

    it "reads what the file declares" do
      body = "apiVersion: aethorframework.org/v1\nkind: Service\n" \
        "metadata: { name: orders }\nspec:\n  runtime: rails\n  http: { port: 4000 }\n"
      expect(manifest(body).settings.port).to eq(4000)
    end

    it "reads how the service names and describes itself" do
      body = "apiVersion: aethorframework.org/v1\nkind: Service\n" \
        "metadata: { name: orders, displayName: Orders, description: Orders of the shop. }\nspec:\n  runtime: rails\n"
      expect(manifest(body).settings.identity)
        .to have_attributes(name: "orders", display_name: "Orders", description: "Orders of the shop.")
    end

    it "is not valid when the schema rejects a value, and then keeps the defaults" do
      body = "apiVersion: aethorframework.org/v1\nkind: Service\n" \
        "metadata: { name: orders }\nspec:\n  runtime: rails\n  http: { port: 99999 }\n"
      expect(manifest(body)).to have_attributes(valid?: false, settings: described_class::Settings.defaults)
    end

    it "only warns about a key the schema does not know" do
      body = "apiVersion: aethorframework.org/v1\nkind: Service\n" \
        "metadata: { name: orders }\nspec:\n  runtime: rails\n  events: {}\n"
      expect(manifest(body)).to have_attributes(valid?: true, warnings: [a_string_including("/spec/events")])
    end

    it "is not valid when the file is not YAML" do
      expect(manifest("spec: ["))
        .to have_attributes(valid?: false, errors: [a_string_starting_with("aethor.yml is not valid YAML")])
    end

    it "is not valid when the file is not a mapping" do
      expect(manifest("- a\n")).to have_attributes(valid?: false, errors: ["aethor.yml must be a mapping"])
    end
  end
end
