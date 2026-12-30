# frozen_string_literal: true

require "tmpdir"
require "aethor/pipeline/rendering/workspace_apps/apps_portal"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalServices do
  let(:copy) { Aethor::Pipeline::Rendering::WorkspaceApps::AppsPortal::Page::Copy }
  let(:checkout) { Dir.mktmpdir("aethor-service-") }
  let(:entry) { instance_double(Aethor::Config::Entries::Repository, absolute_path: checkout) }

  after do
    FileUtils.remove_entry(checkout)
  end

  describe ".fields" do
    subject(:fields) { described_class.fields(entry, "cart.acme.localhost", copy:) }

    it "says it is a service" do
      expect(fields.fetch(:kind)).to eq("service")
    end

    it "gives it the icon of its language" do
      expect(fields.fetch(:icon)).to eq("lang-ruby")
    end

    it "gives it the address of its host" do
      expect(fields.fetch(:url)).to eq("https://cart.acme.localhost")
    end

    it "gives it the health route Rails answers by default" do
      expect(fields.fetch(:check)).to eq("GET /up")
    end

    it "lists its port and its health check as its details" do
      expect(fields.fetch(:details)).to eq([["Port", "3000"], ["Health check", "GET /up"]])
    end

    context "when the checkout pins a Ruby version" do
      before do
        File.write(File.join(checkout, ".ruby-version"), "ruby-4.0.1\n")
      end

      it "gives the version of the language" do
        expect(fields.fetch(:language)).to eq(name: "Ruby", version: "4.0.1", icon: "lang-ruby")
      end
    end

    context "when the checkout pins none" do
      it "gives the language without a version" do
        expect(fields.fetch(:language)).to eq(name: "Ruby", version: nil, icon: "lang-ruby")
      end
    end

    context "when the service declares its own port and health route" do
      before do
        File.write(
          File.join(checkout, "aethor.yml"),
          "apiVersion: aethorframework.org/v1\nkind: Service\nmetadata:\n  name: cart\n" \
            "spec:\n  runtime: rails\n  http: { port: 4000, health: /healthz }\n",
        )
      end

      it "gives that route" do
        expect(fields.fetch(:check)).to eq("GET /healthz")
      end

      it "gives that port among the details" do
        expect(fields.fetch(:details).first).to eq(%w[Port 4000])
      end
    end
  end
end
