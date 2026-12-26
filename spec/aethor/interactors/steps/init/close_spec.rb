# frozen_string_literal: true

require "aethor/interactors/steps/init/close"

RSpec.describe Aethor::Interactors::Steps::Init::Close do
  let(:report) { instance_double(Aethor::Presenters::Init, started: nil, stopped: nil) }
  let(:portal) { Aethor::Pipeline::Rendering::WorkspaceApps::AppsPortal }
  let(:modules) { [Aethor::Adapters::Registry.default_adapter(:ingress).module_name] }

  def close(**context)
    described_class.call(init_report: report, service_names: %w[cart pay], **context)
  end

  def actions(ending)
    steps = nil
    expect(report).to have_received(ending) { |**arguments| steps = arguments.fetch(:steps) }
    steps.map(&:action)
  end

  before do
    allow(portal).to receive_messages(enabled?: true, url: "https://apps.localhost")
    allow(Aethor::Pipeline::Resolution::Engine)
      .to receive(:resolve_defaults)
      .and_return(instance_double(Aethor::Pipeline::Resolution::ResolvedDefinition, modules:))
    allow(Aethor::Pipeline::Runtime::PlatformStack).to receive(:running?).and_return(false)
  end

  context "when the containers started" do
    before do
      close(stack_ready: true)
    end

    it "names the apps portal" do
      expect(report).to have_received(:started).with(hash_including(portal: "https://apps.localhost"))
    end

    it "points at what runs" do
      expect(actions(:started)).to eq(["aethor status", "aethor shell cart"])
    end
  end

  context "when they did not start" do
    before do
      close(initialize_projects: true)
    end

    it "ends as stopped" do
      expect(report).not_to have_received(:started)
    end

    it "points at the doctor, at up, and at sync for the projects left to initialize" do
      expect(actions(:stopped)).to eq(["aethor doctor", "aethor up", "aethor sync"])
    end
  end

  it "names no portal when the stack has no ingress" do
    allow(Aethor::Pipeline::Resolution::Engine)
      .to receive(:resolve_defaults)
      .and_return(instance_double(Aethor::Pipeline::Resolution::ResolvedDefinition, modules: []))
    close(stack_ready: true)
    expect(report).to have_received(:started).with(hash_including(portal: nil))
  end
end
