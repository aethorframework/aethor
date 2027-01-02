# frozen_string_literal: true

require "aethor/interactors/steps/stack/soft_start"

RSpec.describe Aethor::Interactors::Steps::Stack::SoftStart do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:session) { instance_double(AethorKit::Spinner::Session, update: nil, map_outcome: nil) }
  let(:result) { described_class.call(shell:, install_ca: true, spinner_factory: ->(_message) {}) }
  let(:running) { false }
  let(:renamed) { [] }

  def stack = Aethor::Pipeline::Runtime::PlatformStack

  def plans = Aethor::Pipeline::Runtime::RenderPlan

  before do
    engine = Aethor::Pipeline::Runtime::EngineResult.new(status: :ok, probe: nil)
    allow(Aethor::Adapters::Runtime::Docker::DockerEngine).to receive(:ensure_engine).and_return(engine)
    allow(stack).to receive_messages(
      runtime_adapter: Aethor::Adapters::Runtime::Docker,
      available?: true,
      running?: running,
      refresh: :refreshed,
      start: :started,
      renamed_stacks: renamed,
      retire_renamed_stack: :retired,
    )
    allow(Aethor::Pipeline::Graph::Builder).to receive(:build_defaults).and_return(nil)
    allow(Aethor::Pipeline::Networking::TlsPolicy).to receive(:from_graph).and_return(nil)
    allow(Aethor::Pipeline::Runtime::StartReport).to receive(:take).and_return({})
    allow(AethorKit::Spinner::Session).to receive(:new).and_return(session)
    allow(Aethor::Support::Verbosity).to receive(:enabled?).and_return(true)
  end

  shared_examples "a rendered start" do
    it "re-renders the Compose artifact" do
      result
      expect(stack).to have_received(:refresh).with(plan: plans.build(refresh: true, install_ca: true))
    end

    it "starts the rendered stack" do
      result
      expect(stack).to have_received(:start).with(plan: plans::RENDERED)
    end

    it "marks the stack ready" do
      expect(result.stack_ready).to be(true)
    end
  end

  context "when the stack is stopped" do
    it_behaves_like "a rendered start"
  end

  # Regression: a running stack kept a Compose file rendered before new clones,
  # so their services and the apps portal were missing (Traefik answered 404).
  context "when the stack is already running" do
    let(:running) { true }

    it_behaves_like "a rendered start"
  end

  # Regression: after metadata.name changed, the stack of the former name kept the ports, and every start
  # failed with "port is already allocated".
  context "when the stack of a former workspace name is left" do
    let(:renamed) { %w[cart] }

    it "stops it before the stack starts" do
      calls = []
      allow(stack).to receive(:retire_renamed_stack) { |name| calls << [:retire, name] && :retired }
      allow(stack).to receive(:start) { calls << [:start] && :started }
      result
      expect(calls).to eq([[:retire, "cart"], [:start]])
    end
  end

  context "when the runtime is unavailable" do
    before do
      allow(stack).to receive_messages(available?: false, unavailable_guidance: nil)
    end

    it "does not render" do
      result
      expect(stack).not_to have_received(:refresh)
    end

    it "leaves the stack not ready" do
      expect(result.stack_ready).to be_nil
    end
  end

  it_behaves_like "a verb that holds the workspace lock" do
    let(:act) { -> { result } }
    let(:writer) { stack }
    let(:write) { :start }
  end
end
