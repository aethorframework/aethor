# frozen_string_literal: true

require "aethor/boot/community"

RSpec.describe Aethor::Pipeline::Doctor::Checks::Images do
  subject(:finding) { described_class.call }

  let(:availability) { instance_double(Aethor::Pipeline::Runtime::ImageAvailability) }
  let(:statuses) { { "prom/prometheus:v3.16.0" => :remote, "postgres:18.6" => :local } }
  let(:lock_present) { true }
  let(:runtime_available) { true }
  let(:reason) { nil }

  before do
    allow(Aethor::Pipeline::Lock::Schema).to receive(:path).and_return("/work/aethor.lock")
    allow(File).to receive(:file?).and_call_original
    allow(File).to receive(:file?).with("/work/aethor.lock").and_return(lock_present)
    allow(Aethor::Pipeline::Lock::Parser).to receive(:load).and_return(LockedImages.lock(statuses.keys))
    allow(described_class).to receive(:available_runtime_id).and_return(runtime_available ? :docker : nil)
    allow(Aethor::Pipeline::Runtime::ImageAvailability)
      .to receive(:new)
      .with("docker", registry: anything)
      .and_return(availability)
    allow(availability).to receive(:status) { |image| statuses.fetch(image) }
    allow(availability).to receive(:reason).and_return(reason)
  end

  it "is ok when every image is available" do
    expect(finding.message).to eq("All 2 images in aethor.lock are available")
  end

  context "when an image does not exist on its registry" do
    let(:statuses) { { "prom/prometheus:3.13" => :missing, "postgres:18.6" => :local } }

    it { expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_ERROR) }
    it { expect(finding.message).to include("module0 (prom/prometheus:3.13)") }
  end

  context "when an image cannot be checked" do
    let(:statuses) { { "postgres:18.6" => :unknown } }

    it { expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_WARNING) }
    it { expect(finding.details.grep(/Registry answer/)).to be_empty }

    context "when the registry answered" do
      let(:reason) { "denied: requested access to the resource is denied" }

      it do
        expect(finding.details.last).to eq("Registry answer: denied: requested access to the resource is denied")
      end
    end
  end

  context "without aethor.lock" do
    let(:lock_present) { false }

    it { expect(finding.message).to eq("Image check skipped (no aethor.lock yet)") }
  end

  context "without a reachable runtime" do
    let(:runtime_available) { false }

    it { expect(finding.message).to eq("Image check skipped (container runtime not reachable)") }
  end
end
