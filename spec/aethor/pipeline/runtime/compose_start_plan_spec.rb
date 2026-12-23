# frozen_string_literal: true

require "json"
require "aethor/pipeline/runtime/compose_start_plan"

RSpec.describe Aethor::Pipeline::Runtime::ComposeStartPlan do
  subject(:plan) do
    described_class.new(%w[docker compose], "/work/render/platform.compose.yml", runner:).call(requested)
  end

  let(:runner) { class_double(Aethor::Support::ProcessRunner) }
  let(:requested) { [] }
  let(:local_images) { %w[postgres:18.6 redis:8.8] }
  let(:failing_builds) { [] }

  let(:services) do
    {
      "prometheus" => { "image" => "prom/prometheus:3.13" },
      "postgres" => { "image" => "postgres:18.6" },
      "redis" => { "image" => "redis:8.8" },
      "grafana" => { "image" => "grafana/grafana:12.3", "depends_on" => { "prometheus" => {} } },
      "app" => { "build" => { "context" => "." }, "image" => "app:dev", "depends_on" => { "postgres" => {} } },
    }
  end

  # The answer of +compose config+: the services, or a failure when there are none.
  def config_result
    return CaptureResults.build(false) unless services

    CaptureResults.build(true, stdout: JSON.generate("services" => services))
  end

  before do
    allow(Aethor::Pipeline::Runtime::ComposeFileArgs).to receive(:prefix).and_return([])
    allow(runner).to receive_messages(capture: CaptureResults.build(true), call: true)
    allow(runner).to receive(:capture).with("docker", "compose", any_args, "build", anything) do |*args|
      CaptureResults.build(!failing_builds.include?(args.last))
    end
    allow(runner)
      .to receive(:capture)
      .with("docker", "compose", any_args, "config", "--format", "json")
      .and_return(config_result)
    allow(runner).to receive(:capture).with("docker", "image", "inspect", anything) do |*args|
      CaptureResults.build(local_images.include?(args.last) || args.last == "grafana/grafana:12.3")
    end
  end

  it { is_expected.to be_partial }

  it "leaves out the service whose image is unavailable" do
    expect(plan.skipped["prometheus"]).to eq([:image, "prom/prometheus:3.13"])
  end

  it "leaves out a service that depends on it" do
    expect(plan.skipped["grafana"]).to eq([:depends_on, ["prometheus"]])
  end

  it "starts every other service" do
    expect(plan.services).to contain_exactly("postgres", "redis", "app")
  end

  def prebuilt = %w[prometheus postgres redis grafana]

  it "pulls only prebuilt images, ignoring pull failures" do
    plan
    expect(runner)
      .to have_received(:capture)
      .with("docker", "compose", any_args, "pull", "--ignore-pull-failures", "--quiet", *prebuilt)
  end

  it "builds each service with a build section on its own, quietly" do
    plan
    expect(runner).to have_received(:capture).with("docker", "compose", any_args, "build", "app")
  end

  context "when verbose" do
    before do
      allow(Aethor::Support::Verbosity).to receive(:enabled?).and_return(true)
    end

    it "streams the build output" do
      plan
      expect(runner).to have_received(:call).with("docker", "compose", any_args, "build", "app")
    end
  end

  context "when a build fails" do
    let(:local_images) { %w[postgres:18.6 redis:8.8 prom/prometheus:3.13] }
    let(:failing_builds) { %w[app] }

    let(:services) do
      worker = { "build" => { "context" => "." }, "image" => "worker:dev", "depends_on" => { "app" => {} } }
      { "worker" => worker }.merge(super())
    end

    it "does not build a service that depends on it" do
      plan
      expect(runner).not_to have_received(:capture).with(any_args, "build", "worker")
    end

    it "leaves out the service that failed to build" do
      expect(plan.skipped["app"]).to eq([:build, "app"])
    end

    it "leaves out a service that depends on it" do
      expect(plan.skipped["worker"]).to eq([:depends_on, ["app"]])
    end

    it "starts every other service" do
      expect(plan.services).to contain_exactly("prometheus", "postgres", "redis", "grafana")
    end
  end

  context "when a service with a build section depends on an unavailable image" do
    let(:services) do
      super().merge(
        "app" => { "build" => { "context" => "." }, "image" => "app:dev", "depends_on" => { "prometheus" => {} } }
      )
    end

    it "does not build it" do
      plan
      expect(runner).not_to have_received(:capture).with(any_args, "build", "app")
    end

    it "leaves it out as a dependent" do
      expect(plan.skipped["app"]).to eq([:depends_on, ["prometheus"]])
    end
  end

  context "when every image is available" do
    let(:local_images) { %w[postgres:18.6 redis:8.8 prom/prometheus:3.13] }

    it { is_expected.not_to be_partial }
    it { expect(plan.services).to be_nil }
  end

  context "when only unavailable services are requested" do
    let(:requested) { %w[prometheus] }

    it { is_expected.to be_empty }
  end

  context "when the compose config cannot be read" do
    let(:services) { nil }

    it "starts everything as before" do
      expect(plan).to eq(described_class::FULL)
    end
  end
end
