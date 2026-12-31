# frozen_string_literal: true

require "aethor/boot/community"

RSpec.describe Aethor::Pipeline::Doctor::Checks::ContainerDrift do
  subject(:finding) { described_class.call }

  let(:drifted) { [] }

  before do
    allow(Aethor::Pipeline::Runtime::PlatformStack::ContainerDrift)
      .to receive(:of_platform_stack)
      .and_return(drifted)
  end

  it "is ok when every container runs the rendered configuration" do
    expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
  end

  it "belongs to the containers" do
    expect(described_class.section).to eq(:containers)
  end

  context "when containers run an older configuration" do
    let(:drifted) { %w[cart postgres] }

    it { expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_WARNING) }

    it "names the services" do
      expect(finding.message).to end_with("gives them: cart, postgres")
    end

    it "asks to create them again" do
      expect(finding.next_steps.map(&:action)).to eq(["aethor up"])
    end
  end
end
