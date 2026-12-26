# frozen_string_literal: true

require "aethor/pipeline/runtime/image_availability"

RSpec.describe Aethor::Pipeline::Runtime::ImageAvailability do
  subject(:availability) { described_class.new("docker", runner:, probe:) }

  let(:runner) { class_double(Aethor::Support::ProcessRunner) }
  let(:probe) { class_double(Aethor::Pipeline::Runtime::ManifestProbe) }
  let(:image) { "prom/prometheus:v3.16.0" }
  let(:answer) { Aethor::Pipeline::Runtime::ManifestProbe::Answer.new(status: :remote, reason: "HTTP 200") }
  let(:cli_inspect) { CaptureResults.build(true) }

  before do
    allow(runner)
      .to receive(:capture).with("docker", "image", "inspect", image)
      .and_return(CaptureResults.build(false))
    allow(probe).to receive(:call).with(image, registry: nil).and_return(answer)
    allow(runner)
      .to receive(:capture)
      .with("docker", "manifest", "inspect", image, timeout: described_class::REGISTRY_TIMEOUT)
      .and_return(cli_inspect)
  end

  it "is remote when the registry has the image" do
    expect(availability.status(image)).to eq(:remote)
  end

  it "does not ask the runtime CLI when the registry answers" do
    availability.status(image)
    expect(runner).not_to have_received(:capture).with("docker", "manifest", any_args)
  end

  context "when the image is on this machine" do
    before do
      allow(runner)
        .to receive(:capture)
        .with("docker", "image", "inspect", image)
        .and_return(CaptureResults.build(true))
    end

    it { expect(availability.status(image)).to eq(:local) }
    it { expect(availability).to be_local(image) }
  end

  context "when the registry says the tag does not exist" do
    let(:answer) { Aethor::Pipeline::Runtime::ManifestProbe::Answer.new(status: :missing, reason: "HTTP 404") }

    it { expect(availability.status(image)).to eq(:missing) }
  end

  context "when the registry cannot be reached" do
    let(:answer) do
      Aethor::Pipeline::Runtime::ManifestProbe::Answer
        .new(status: :unknown, reason: "registry-1.docker.io: no such host")
    end

    it "keeps the registry's answer" do
      availability.status(image)
      expect(availability.reason(image)).to eq("registry-1.docker.io: no such host")
    end
  end

  context "when the registry needs credentials" do
    let(:answer) do
      Aethor::Pipeline::Runtime::ManifestProbe::Answer.new(status: :credentials_required, reason: "HTTP 401")
    end

    it "asks the runtime CLI, which has the user's logins" do
      expect(availability.status(image)).to eq(:remote)
    end

    context "when the runtime CLI says the tag does not exist" do
      let(:cli_inspect) { CaptureResults.build(false, stderr: "no such manifest: docker.io/prom/prometheus:3.13") }

      it { expect(availability.status(image)).to eq(:missing) }
    end

    context "when the runtime CLI fails too" do
      let(:cli_inspect) { CaptureResults.build(false, stderr: "denied: requested access to the resource is denied") }

      it "is unknown with the last line of the CLI's answer" do
        expect([availability.status(image), availability.reason(image)])
          .to eq([:unknown, "denied: requested access to the resource is denied"])
      end
    end
  end
end
