# frozen_string_literal: true

require "aethor/interactors/concerns/holds_workspace_lock"
require "aethor/interactors/concerns/staged_stack_start"

RSpec.describe Aethor::Interactors::Concerns::StagedStackStart do
  include_context "with a workspace without services"

  let(:spinner) { instance_double(AethorKit::Spinner::Session, update: nil) }
  let(:service) { "web" }
  let(:install_ca) { false }
  let(:host) { host_class.new(service:, install_ca:) }

  let(:host_class) do
    Class.new do
      include Aethor::Interactors::Concerns::HoldsWorkspaceLock
      include Aethor::Interactors::Concerns::StagedStackStart

      attr_reader :service, :lines

      def initialize(service:, install_ca:)
        @service = service
        @install_ca = install_ca
        @labels = { spinner_refreshing: "spinner_refreshing", spinner: "spinner" }
      end

      def install_ca? = @install_ca

      def run(spinner) = run_staged_start(spinner)

      def translate(key) = @labels.fetch(key)

      def verbose? = false

      def say_status(status, message, color) = (@lines ||= []) << [status, message, color]

      def announce = announce_skipped_services

      def announce_uncloned = announce_uncloned_services
    end
  end

  def plans = Aethor::Pipeline::Runtime::RenderPlan

  def stack = Aethor::Pipeline::Runtime::PlatformStack

  before do
    allow(Aethor::Support::Verbosity).to receive(:enabled?).and_return(true)
    allow(stack).to receive_messages(refresh: :refreshed, start: :started)
  end

  describe "the default staged start" do
    it "returns the start outcome" do
      expect(host.run(spinner)).to eq(:started)
    end

    it "refreshes with a forced plan then starts rendered", :aggregate_failures do
      host.run(spinner)
      expect(stack).to have_received(:refresh).with(plan: plans.build(refresh: true, install_ca: false)).ordered
      expect(stack).to have_received(:start).with(plan: plans::RENDERED, service: "web").ordered
    end
  end

  describe "spinner updates" do
    before do
      host.run(spinner)
    end

    it "announces the refresh stage first" do
      expect(spinner).to have_received(:update).with("spinner_refreshing").ordered
    end

    it "announces the start stage after it" do
      expect(spinner).to have_received(:update).with("spinner").ordered
    end
  end

  context "when the CA should be installed" do
    let(:install_ca) { true }

    it "refreshes with a plan that installs the CA" do
      host.run(spinner)
      expect(stack).to have_received(:refresh).with(plan: plans.build(refresh: true, install_ca: true))
    end
  end

  context "when starting the whole stack" do
    let(:service) { nil }

    it "omits the service argument" do
      host.run(spinner)
      expect(stack).to have_received(:start).with(plan: plans::RENDERED)
    end
  end

  context "when the refresh fails" do
    before do
      allow(stack).to receive(:refresh).and_return(:failed)
    end

    it "reports :failed" do
      expect(host.run(spinner)).to eq(:failed)
    end

    it "does not start" do
      host.run(spinner)
      expect(stack).not_to have_received(:start)
    end
  end

  describe "#announce_skipped_services" do
    before do
      Aethor::Pipeline::Runtime::StartReport.record(
        "prometheus" => [:image, "prom/prometheus:3.13"],
        "grafana" => [:depends_on, ["prometheus"]],
      )
      host.announce
    end

    it "names the service and its unavailable image" do
      expect(host.lines)
        .to include([:skipped, "prometheus not started: image prom/prometheus:3.13 is not available", :yellow])
    end

    it "names the dependency that kept a service from starting" do
      expect(host.lines).to include([:skipped, "grafana not started: depends on prometheus", :yellow])
    end

    it "ends with how to fix it" do
      expect(host.lines.last.first).to eq(:warn)
    end

    it "clears the report" do
      expect(Aethor::Pipeline::Runtime::StartReport.take).to eq({})
    end
  end

  describe "#announce_uncloned_services" do
    let(:service) { nil }

    def warn_message
      [
        [
          :warn,
          "Not cloned, so not started: orders, pay (declared in workspace.yml). Run aethor init to clone them",
          :yellow,
        ],
      ]
    end

    def uncloned(*names)
      entries = names.map { |name| instance_double(Aethor::Config::Entries::Repository, name:) }
      allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive(:missing_entries).and_return(entries)
      host.announce_uncloned
    end

    it "names the services that have no clone and the command that clones them" do
      uncloned("orders", "pay")
      expect(host.lines).to eq(warn_message)
    end

    it "says nothing when every service is cloned" do
      uncloned
      expect(host.lines).to be_nil
    end

    context "when starting one service" do
      let(:service) { "web" }

      it "says nothing" do
        uncloned("orders")
        expect(host.lines).to be_nil
      end
    end
  end
end
