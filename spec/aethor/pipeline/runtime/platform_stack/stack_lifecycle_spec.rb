# frozen_string_literal: true

require "aethor/pipeline/runtime/platform_stack"

RSpec.describe Aethor::Pipeline::Runtime::PlatformStack::StackLifecycle do
  let(:runtime_available) { true }
  let(:engine_success) { true }
  let(:engine_result) { Aethor::Pipeline::Runtime::ExecuteResult.new(engine_success, :up, :docker) }

  def engine = Aethor::Pipeline::Runtime::Engine

  def probe = Aethor::Pipeline::Runtime::PlatformStack::RuntimeProbe

  def plans = Aethor::Pipeline::Runtime::RenderPlan

  def inspector = Aethor::Pipeline::Runtime::PlatformStack::ComposeInspector

  before do
    allow(probe).to receive(:available?).and_return(runtime_available)
    allow(engine).to receive_messages(execute_defaults: engine_result, refresh_defaults: nil)
    allow(Aethor::Pipeline::Runtime::ComposeProjectName).to receive(:ensure_current!)
  end

  describe ".refresh" do
    context "with a given plan" do
      subject(:result) { described_class.refresh(plan: plans::RENDERED) }

      before do
        result
      end

      it { is_expected.to eq(:refreshed) }

      it "passes the plan to the engine" do
        expect(engine).to have_received(:refresh_defaults).with(plan: plans::RENDERED)
      end
    end

    it "defaults to the FORCED plan" do
      described_class.refresh
      expect(engine).to have_received(:refresh_defaults).with(plan: plans::FORCED)
    end

    it "reports :failed when rendering raises" do
      allow(engine).to receive(:refresh_defaults).and_raise(Aethor::Pipeline::Rendering::RenderError, ["boom"])
      expect(described_class.refresh).to eq(:failed)
    end

    it "reports :failed when networking raises" do
      allow(engine).to receive(:refresh_defaults).and_raise(Aethor::Pipeline::Networking::NetworkingError, ["boom"])
      expect(described_class.refresh).to eq(:failed)
    end

    it "checks that workspace.yml still has the rendered name" do
      described_class.refresh
      expect(Aethor::Pipeline::Runtime::ComposeProjectName).to have_received(:ensure_current!)
    end

    it "stops the run when workspace.yml was renamed during the render" do
      renamed = Aethor::Pipeline::Runtime::WorkspaceRenamedError.new("renamed")
      allow(Aethor::Pipeline::Runtime::ComposeProjectName).to receive(:ensure_current!).and_raise(renamed)
      expect { described_class.refresh }.to raise_error(renamed)
    end

    context "when the runtime is unavailable" do
      subject(:result) { described_class.refresh }

      let(:runtime_available) { false }

      before do
        result
      end

      it { is_expected.to eq(:unavailable) }

      it "does not call the engine" do
        expect(engine).not_to have_received(:refresh_defaults)
      end
    end
  end

  describe ".start" do
    before do
      allow(inspector).to receive(:running?).and_return(true)
    end

    context "with a service and a plan" do
      subject(:result) { described_class.start(service: "web", plan: plans::RENDERED) }

      before do
        result
      end

      it { is_expected.to eq(:started) }

      it "uses the given plan and the up action for the named service" do
        expect(engine)
          .to have_received(:execute_defaults)
          .with(action: :up, services: ["web"], plan: plans::RENDERED)
      end
    end

    it "defaults to the FORCED plan and no services" do
      described_class.start
      expect(engine)
        .to have_received(:execute_defaults)
        .with(action: :up, services: [], plan: plans::FORCED)
    end

    it "reports :failed when nothing is running afterwards" do
      allow(inspector).to receive(:running?).and_return(false)
      expect(described_class.start).to eq(:failed)
    end

    context "when the engine fails" do
      let(:engine_success) { false }

      it "reports :failed" do
        expect(described_class.start).to eq(:failed)
      end
    end

    context "when a stack listener refuses" do
      before do
        allow(engine)
          .to receive(:execute_defaults)
          .and_raise(Aethor::Pipeline::Networking::NetworkingError, ["The edge did not start."])
      end

      after do
        Aethor::Pipeline::Runtime::FailureReport.take
      end

      it "reports :failed" do
        expect(described_class.start).to eq(:failed)
      end

      it "keeps why for the command" do
        described_class.start
        expect(Aethor::Pipeline::Runtime::FailureReport.take).to eq(["The edge did not start."])
      end
    end
  end

  describe "verbs other than start" do
    context "with stop" do
      subject(:result) { described_class.stop(service: "db") }

      before do
        result
      end

      it { is_expected.to eq(:stopped) }

      it "uses the AUTO plan" do
        expect(engine)
          .to have_received(:execute_defaults)
          .with(action: :stop, services: ["db"], plan: plans::AUTO)
      end
    end

    context "with remove" do
      subject(:result) { described_class.remove(service: "db") }

      before do
        result
      end

      it { is_expected.to eq(:removed) }

      it "uses the AUTO plan" do
        expect(engine)
          .to have_received(:execute_defaults)
          .with(action: :remove, services: ["db"], plan: plans::AUTO)
      end
    end

    context "with down" do
      subject(:result) { described_class.down }

      before do
        result
      end

      it { is_expected.to eq(:removed) }

      it "takes the whole stack down with the AUTO plan" do
        expect(engine)
          .to have_received(:execute_defaults)
          .with(action: :down, services: [], plan: plans::AUTO)
      end
    end

    context "with restart" do
      subject(:result) { described_class.restart }

      before do
        result
      end

      it { is_expected.to eq(:restarted) }

      it "uses the AUTO plan" do
        expect(engine)
          .to have_received(:execute_defaults)
          .with(action: :restart, services: [], plan: plans::AUTO)
      end
    end
  end

  describe ".rebuild" do
    let(:calls) { [] }

    before do
      allow(inspector).to receive(:with_artifact).and_yield
    end

    context "with a padded service name" do
      subject(:result) { described_class.rebuild(service: " web ") }

      before do
        allow(engine).to receive(:execute_defaults) do |**options|
          engine_result.tap { calls << options.values_at(:action, :services) }
        end
        result
      end

      it { is_expected.to eq(:rebuilt) }

      it "builds then ups the stripped service name" do
        expect(calls).to eq([[:build, ["web"]], [:up, ["web"]]])
      end
    end

    context "with a blank service" do
      subject(:result) { described_class.rebuild(service: "  ") }

      before do
        result
      end

      it { is_expected.to eq(:failed) }

      it "does not call the engine" do
        expect(engine).not_to have_received(:execute_defaults)
      end
    end

    context "when the engine fails" do
      let(:engine_success) { false }

      it "reports :failed" do
        expect(described_class.rebuild(service: "web")).to eq(:failed)
      end
    end
  end

  describe ".prune_build_cache" do
    before do
      allow(probe).to receive(:runtime_name).and_return("docker")
    end

    it "reports :pruned when the runtime command succeeds" do
      allow(Aethor::Support::ProcessRunner).to receive(:call).with("docker", "builder", "prune", "-f").and_return(true)
      expect(described_class.prune_build_cache).to eq(:pruned)
    end

    it "reports :failed when the runtime command fails" do
      allow(Aethor::Support::ProcessRunner).to receive(:call).and_return(false)
      expect(described_class.prune_build_cache).to eq(:failed)
    end
  end
end
