# frozen_string_literal: true

require "aethor/pipeline/runtime/compose_commands"

RSpec.describe Aethor::Pipeline::Runtime::ComposeCommands do
  subject(:commands) { described_class.new(adapter) }

  let(:start_plan) { instance_double(Aethor::Pipeline::Runtime::ComposeStartPlan, call: plan) }
  let(:plan) { start_plan_class::FULL }
  let(:request) { Aethor::Pipeline::Runtime::ExecuteRequest.new(action:, artifact_path: "/work/platform.compose.yml") }
  let(:action) { :up }

  let(:adapter) do
    Class.new do
      def runtime_id = :docker

      private

      def compose_command = %w[docker compose]
    end.new
  end

  def start_plan_class = Aethor::Pipeline::Runtime::ComposeStartPlan

  before do
    allow(Aethor::Pipeline::Runtime::ComposeFileArgs).to receive(:prefix).and_return([])
    allow(Aethor::Support::Verbosity).to receive(:enabled?).and_return(true)
    allow(start_plan_class).to receive(:new).and_return(start_plan)
    allow(Aethor::Support::ProcessRunner).to receive(:call).and_return(true)
    Aethor::Pipeline::Runtime::StartReport.take
  end

  it "starts every service when nothing is left out" do
    commands.execute(request)
    expect(Aethor::Support::ProcessRunner)
      .to have_received(:call)
      .with("docker", "compose", "-f", "/work/platform.compose.yml", *described_class::ACTION_ARGS.fetch(:up))
  end

  context "when a service is removed" do
    let(:action) { :remove }

    it "stops and removes its container without asking" do
      commands.execute(request)
      expect(Aethor::Support::ProcessRunner)
        .to have_received(:call)
        .with("docker", "compose", "-f", "/work/platform.compose.yml", "rm", "--stop", "--force")
    end
  end

  context "when some services are left out" do
    let(:plan) { start_plan_class::Plan.new(services: %w[postgres redis], skipped: { "prometheus" => [:image, "x"] }) }

    def up_args = [*described_class::ACTION_ARGS.fetch(:up), "postgres", "redis"]

    it "starts only the startable services" do
      commands.execute(request)
      expect(Aethor::Support::ProcessRunner)
        .to have_received(:call).with("docker", "compose", "-f", "/work/platform.compose.yml", *up_args)
    end

    it "records what was left out for the command to report" do
      commands.execute(request)
      expect(Aethor::Pipeline::Runtime::StartReport.take).to eq("prometheus" => [:image, "x"])
    end

    it "succeeds" do
      expect(commands.execute(request).success).to be(true)
    end
  end

  context "when nothing can be started" do
    let(:plan) { start_plan_class::Plan.new(services: [], skipped: { "prometheus" => [:image, "x"] }) }

    it "fails without calling compose up" do
      expect(commands.execute(request).success).to be(false)
    end
  end

  context "with another action" do
    let(:action) { :stop }

    it "does not plan the start" do
      commands.execute(request)
      expect(start_plan_class).not_to have_received(:new)
    end
  end

  describe "#exec" do
    subject(:result) { commands.exec(request) }

    let(:request) do
      Aethor::Pipeline::Runtime::ExecRequest.new(
        artifact_path: "/w.yml",
        service: "cart",
        command: %w[bin/rails db:prepare],
        wait: :healthy,
      )
    end

    before do
      allow(Aethor::Support::ProcessRunner)
        .to receive(:call)
        .with("docker", "compose", "-f", "/w.yml", "up", any_args)
        .and_return(true)
    end

    it "runs the command once the service is healthy" do
      result
      expect(Aethor::Support::ProcessRunner)
        .to have_received(:call)
        .with("docker", "compose", "-f", "/w.yml", "exec", "-T", "cart", "bin/rails", "db:prepare")
    end

    context "when the service never gets healthy" do
      before do
        allow(Aethor::Support::ProcessRunner)
          .to receive(:call)
          .with("docker", "compose", "-f", "/w.yml", "up", any_args)
          .and_return(false)
      end

      it { expect(result.success).to be(false) }

      it "does not run the command" do
        result
        expect(Aethor::Support::ProcessRunner)
          .not_to have_received(:call)
          .with(any_args, "exec", "-T", "cart", "bin/rails", "db:prepare")
      end
    end

    context "without waiting" do
      let(:request) do
        Aethor::Pipeline::Runtime::ExecRequest.new(
          artifact_path: "/w.yml",
          service: "cart",
          command: %w[bin/rails db:prepare],
          wait: :none,
        )
      end

      it "does not wait" do
        result
        expect(Aethor::Support::ProcessRunner)
          .not_to have_received(:call)
          .with("docker", "compose", "-f", "/w.yml", "up", any_args)
      end
    end
  end
end
