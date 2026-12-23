# frozen_string_literal: true

require "aethor/boot/community"

RSpec.describe Aethor::Pipeline::Doctor::Checks::DetachedContainers do
  subject(:finding) { described_class.call }

  let(:names) { [] }

  before do
    allow(Aethor::Pipeline::Runtime::PlatformStack).to receive(:detached_containers).and_return(names)
  end

  it "is ok when every container is on the network of the stack" do
    expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
  end

  it "belongs to the containers" do
    expect(described_class.section).to eq(:containers)
  end

  context "when containers are off the network of the stack" do
    let(:names) { %w[billing-core-1 billing-dwlr-1] }

    it { expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_ERROR) }

    it "names them" do
      expect(finding.message).to end_with("cannot start again: billing-core-1, billing-dwlr-1")
    end

    it "asks to remove them, then to start the stack" do
      expect(finding.next_steps.map(&:action)).to eq(["aethor down --remove", "aethor up"])
    end
  end
end
