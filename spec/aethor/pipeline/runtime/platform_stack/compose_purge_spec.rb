# frozen_string_literal: true

require "tmpdir"
require "aethor/pipeline/runtime/platform_stack"

RSpec.describe Aethor::Pipeline::Runtime::PlatformStack::ComposePurge do
  let(:dir) { Dir.mktmpdir("aethor-purge") }
  let(:compose_file) { File.join(dir, "compose.yml") }
  let(:success) { true }
  let(:stack_available) { true }

  def runtime = Aethor::Pipeline::Runtime

  def engine = runtime::Engine

  def purge(**options) = described_class.call(artifact_path: compose_file, **options)

  before do
    File.write(compose_file, "services: {}\n")
    allow(Aethor::Pipeline::Runtime::PlatformStack).to receive(:available?).and_return(stack_available)
    allow(engine).to receive(:execute_defaults).and_return(runtime::ExecuteResult.new(success, :purge, :docker))
  end

  after do
    FileUtils.remove_entry(dir)
  end

  context "when remove_volumes is false" do
    subject(:result) { purge(remove_volumes: false) }

    before do
      result
    end

    it { is_expected.to eq(:purged) }

    it "keeps volumes" do
      expect(engine)
        .to have_received(:execute_defaults)
        .with(action: :purge, artifact_path: compose_file, volumes: :keep)
    end
  end

  it "removes volumes when requested" do
    described_class.call(remove_volumes: true, artifact_path: Pathname(compose_file))
    expect(engine)
      .to have_received(:execute_defaults)
      .with(action: :purge, artifact_path: compose_file, volumes: :remove)
  end

  context "with an explicit artifact path that does not exist" do
    subject(:result) { described_class.call(remove_volumes: true, artifact_path: File.join(dir, "missing.yml")) }

    before do
      result
    end

    it { is_expected.to eq(:skipped) }

    it "does not call the engine" do
      expect(engine).not_to have_received(:execute_defaults)
    end
  end

  context "when the engine fails" do
    let(:success) { false }

    it "reports :failed" do
      expect(purge(remove_volumes: false)).to eq(:failed)
    end
  end

  context "when the runtime stack is unavailable" do
    let(:stack_available) { false }

    it "reports :unavailable" do
      expect(purge(remove_volumes: false)).to eq(:unavailable)
    end
  end

  it "reports :unavailable when the runtime raises" do
    allow(engine).to receive(:execute_defaults).and_raise(runtime::RuntimeError, ["gone"])
    expect(purge(remove_volumes: false)).to eq(:unavailable)
  end

  context "with the default artifact path" do
    subject(:result) { described_class.call(remove_volumes: true) }

    let(:default_path) { File.join(dir, "default.yml") }

    before do
      allow(runtime::Discovery).to receive(:default_compose_path).and_return(Pathname(default_path))
      allow(engine::ComposeArtifact).to receive(:ensure!) { File.write(default_path, "services: {}\n") }
    end

    context "when the artifact is missing" do
      before do
        result
      end

      it { is_expected.to eq(:purged) }

      it "materializes it without TLS" do
        expect(engine::ComposeArtifact)
          .to have_received(:ensure!)
          .with(artifact_path: default_path, plan: runtime::RenderPlan::WITHOUT_TLS)
      end

      it "purges the materialized artifact" do
        expect(engine)
          .to have_received(:execute_defaults)
          .with(action: :purge, artifact_path: default_path, volumes: :remove)
      end
    end

    context "when materialization leaves no file" do
      before do
        allow(engine::ComposeArtifact).to receive(:ensure!)
      end

      it { is_expected.to eq(:skipped) }
    end
  end
end
