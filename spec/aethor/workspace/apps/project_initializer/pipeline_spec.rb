# frozen_string_literal: true

require "aethor/workspace/apps/project_initializer"

RSpec.describe Aethor::Workspace::Apps::ProjectInitializer::Pipeline do
  subject(:pipeline) { described_class.new(repo: "repo", path: "/repo", skip_platform_containers: true) }

  let(:manifest) { nil }
  let(:detected_type) { :rails }
  let(:bundler_status) { :ok }

  let(:steps) do
    [
      class_double(apps::InitSteps::InitStep, id: :runtime, call: :ok),
      class_double(apps::InitSteps::InitStep, id: :bundler, call: bundler_status)
    ]
  end

  def apps = Aethor::Workspace::Apps

  def outcome_class = Aethor::Workspace::Apps::ProjectInitializer::Outcome

  before do
    allow(apps::Manifest).to receive(:load).with("/repo").and_return(manifest)
    allow(apps::Detector).to receive(:detect).with("/repo").and_return(detected_type)
    allow(apps::PipelineBuilder).to receive(:build).and_return(steps)
  end

  context "when every step succeeds" do
    let(:announced) { [] }

    before do
      pipeline.run { |step| announced << step }
    end

    it "announces every step in order" do
      expect(announced).to eq(%i[runtime bundler])
    end

    it "reports :initialized" do
      expect(pipeline.run).to eq(outcome_class.build(:initialized))
    end

    it "builds the pipeline from the detected project type" do
      expect(apps::PipelineBuilder)
        .to have_received(:build)
        .with(path: "/repo", project_type: :rails, repo: "repo", manifest: nil)
    end

    it "passes a context carrying the repo, path, type and container flag to each step" do
      expect(steps.last)
        .to have_received(:call)
        .with(apps::Context.new(repo: "repo", path: "/repo", project_type: :rails, skip_platform_containers: true))
    end
  end

  context "when a manifest declares the project type" do
    let(:manifest) { instance_double(apps::Manifest, project_type: :gem) }

    before do
      pipeline.run
    end

    it "does not detect the type" do
      expect(apps::Detector).not_to have_received(:detect)
    end

    it "builds the pipeline from the manifest type" do
      expect(apps::PipelineBuilder).to have_received(:build).with(hash_including(project_type: :gem, manifest:))
    end
  end

  context "when a step fails" do
    let(:bundler_status) { :failed }

    let(:steps) do
      [
        class_double(apps::InitSteps::InitStep, id: :runtime, call: :ok),
        class_double(apps::InitSteps::InitStep, id: :bundler, call: bundler_status),
        class_double(apps::InitSteps::InitStep, id: :hooks, call: :ok)
      ]
    end

    it "reports the failing step" do
      expect(pipeline.run).to eq(outcome_class.build(:failed, step: :bundler))
    end

    it "does not run later steps" do
      pipeline.run
      expect(steps.last).not_to have_received(:call)
    end
  end

  context "when a step is unavailable" do
    let(:bundler_status) { :unavailable }

    it "reports :unavailable with the step" do
      expect(pipeline.run).to eq(outcome_class.build(:unavailable, step: :bundler))
    end
  end

  context "when a step is skipped" do
    let(:bundler_status) { :skipped }

    it "continues and reports :initialized" do
      expect(pipeline.run).to eq(outcome_class.build(:initialized))
    end
  end

  context "when the project type is unknown and the pipeline empty" do
    let(:detected_type) { apps::Detector::UNKNOWN }
    let(:steps) { [] }
    let(:announced) { [] }

    it "reports :unsupported" do
      expect(pipeline.run { |step| announced << step }).to eq(outcome_class.build(:unsupported))
    end

    it "announces no steps" do
      pipeline.run { |step| announced << step }
      expect(announced).to be_empty
    end
  end
end
