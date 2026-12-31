# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_lifecycle"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalLifecycle do
  let(:workspace_apps) { Aethor::Pipeline::Rendering::WorkspaceApps }

  describe ".managed" do
    subject(:lifecycle) { described_class.managed("cart") }

    it { is_expected.to be_managed }
    it { expect(lifecycle.to_h).to eq(service: "cart", unmanaged: nil) }
  end

  describe ".unmanaged" do
    subject(:lifecycle) { described_class.unmanaged(:no_container) }

    it { is_expected.not_to be_managed }
    it { expect(lifecycle.to_h).to eq(service: nil, unmanaged: :no_container) }
  end

  describe ".of_application" do
    let(:entry) { instance_double(Aethor::Config::Entries::Repository, name: "cart") }

    before do
      allow(workspace_apps::Candidate).to receive(:reason).with(entry).and_return(reason)
    end

    context "when the render takes it" do
      let(:reason) { nil }

      it { expect(described_class.of_application(entry)).to eq(described_class.managed("cart")) }
    end

    context "when the render skips it" do
      let(:reason) { :not_cloned }

      it { expect(described_class.of_application(entry)).to eq(described_class.unmanaged(:not_cloned)) }
    end
  end

  describe ".of_capability" do
    let(:compose_path) { "compose/postgres.compose.yml" }
    let(:document) { instance_double(Aethor::Pipeline::Modules::Document, compose_path:) }
    let(:offer) { instance_double(workspace_apps::PortalCapabilities::Offer, name: "postgres", document:) }

    context "when its module has a Compose service" do
      it { expect(described_class.of_capability(offer)).to eq(described_class.managed("postgres")) }
    end

    context "when its module has no Compose service" do
      let(:compose_path) { nil }

      it { expect(described_class.of_capability(offer)).to eq(described_class.unmanaged(:no_container)) }
    end
  end

  describe ".of_site" do
    let(:placement) { workspace_apps::StaticSites::Placement.new(site:, host: "api.sample.localhost") }
    let(:enabled) { true }

    let(:site) do
      Aethor::Extensions::StaticSite.new(name: "api-docs", subdomain: "api", directory: Dir.tmpdir, enabled:)
    end

    context "when the stack serves it" do
      it "takes its service" do
        expect(described_class.of_site(placement)).to eq(described_class.managed("aethor_site_api_docs"))
      end
    end

    context "when it is off" do
      let(:enabled) { false }

      it { expect(described_class.of_site(placement)).to eq(described_class.unmanaged(:off)) }
    end
  end
end
