# frozen_string_literal: true

require "aethor/interactors/concerns/engine_ensure"

RSpec.describe Aethor::Interactors::Concerns::EngineEnsure do
  subject(:step) { host.new(shell, Interactor::Context.new(start_engine: false)) }

  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }

  let(:probe) do
    Aethor::Pipeline::Runtime::AvailabilityResult.unavailable(
      reason: :daemon,
      message: "Engine is down.",
      resolution: [],
    )
  end

  # Runs the concern the way an interactor does: a shell and a context, nothing else.
  let(:host) do
    Class.new do
      include Aethor::Interactors::Concerns::EngineEnsure

      attr_reader :context

      def initialize(shell, context)
        @shell = shell
        @context = context
      end

      def run = ensure_engine!

      def say_status(*) = @shell.say_status(*)
    end
  end

  def result(status)
    Aethor::Pipeline::Runtime::EngineResult.new(status:, probe:)
  end

  before do
    allow(Aethor::Pipeline::Runtime::PlatformStack)
      .to receive(:runtime_adapter)
      .and_return(Aethor::Adapters::Runtime::Docker)
  end

  it "says nothing when the engine is down and no start was asked for" do
    allow(Aethor::Adapters::Runtime::Docker::DockerEngine)
      .to receive(:ensure_engine)
      .with(start: false).and_return(result(:skipped))
    step.run
    expect(shell).not_to have_received(:say_status)
  end

  it "warns when a start was attempted and failed" do
    allow(Aethor::Adapters::Runtime::Docker::DockerEngine).to receive(:ensure_engine).and_return(result(:failed))
    step.run
    expect(shell).to have_received(:say_status).with(:warn, "The Docker engine did not start: Engine is down.", :yellow)
  end

  it "announces an engine it started" do
    allow(Aethor::Adapters::Runtime::Docker::DockerEngine).to receive(:ensure_engine).and_return(result(:started))
    step.run
    expect(shell).to have_received(:say_status).with(:ok, "The Docker engine is running.", :green)
  end
end
