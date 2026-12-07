# frozen_string_literal: true

require "aethor/interactors/concerns/apps_portal_link"

RSpec.describe Aethor::Interactors::Concerns::AppsPortalLink do
  let(:apps) { Aethor::Pipeline::Rendering::WorkspaceApps::AppsPortal }
  let(:modules) { [Aethor::Pipeline::Networking::Schema::INGRESS_MODULE] }
  let(:resolved) { instance_double(Aethor::Pipeline::Resolution::ResolvedDefinition, modules:) }

  let(:command) do
    Class.new do
      include Aethor::Interactors::Concerns::AppsPortalLink

      attr_reader :lines

      def say_status(status, message, color) = (@lines ||= []) << [status, message, color]

      def announce = announce_apps_portal
    end.new
  end

  before do
    allow(apps).to receive_messages(enabled?: true, url: "https://apps.acme.localhost")
    allow(Aethor::Pipeline::Resolution::Engine).to receive(:resolve_defaults).and_return(resolved)
  end

  describe "#announce_apps_portal" do
    it "prints the URL of the apps portal as a portal line" do
      command.announce
      expect(command.lines).to eq([[:portal, "https://apps.acme.localhost", :cyan]])
    end

    it "says nothing when the workspace has no services" do
      allow(apps).to receive(:enabled?).and_return(false)
      command.announce
      expect(command.lines).to be_nil
    end
  end

  describe Aethor::Interactors::Concerns::AppsPortalLink::Portal do
    it "is nil without the ingress module" do
      allow(Aethor::Pipeline::Resolution::Engine)
        .to receive(:resolve_defaults)
        .and_return(instance_double(Aethor::Pipeline::Resolution::ResolvedDefinition, modules: []))
      expect(described_class.url).to be_nil
    end

    it "is nil when the workspace does not resolve" do
      allow(Aethor::Pipeline::Resolution::Engine)
        .to receive(:resolve_defaults)
        .and_raise(Aethor::Pipeline::Resolution::ResolutionError, "no profile")
      expect(described_class.url).to be_nil
    end
  end
end
