# frozen_string_literal: true

require "aethor/boot/community"

RSpec.describe Aethor::Pipeline::Doctor::Checks::RenamedStacks do
  subject(:finding) { described_class.call }

  let(:names) { [] }

  before do
    allow(Aethor::Pipeline::Runtime::PlatformStack).to receive(:renamed_stacks).and_return(names)
    allow(Aethor::Pipeline::Pack::Workspace::Namespace).to receive(:current).and_return("shop")
  end

  it "is ok when no stack of a former name is left" do
    expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
  end

  it "belongs to the containers" do
    expect(described_class.section).to eq(:containers)
  end

  context "when the stack of a former name is left" do
    let(:names) { %w[cart] }

    it { expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_WARNING) }

    it "names the stack and why it is in the way" do
      expect(finding.message).to eq("The stack of cart, a former name of this workspace, holds the ports of the stack")
    end

    it "asks for aethor up, which stops it" do
      expect(finding.resolution).to eq(
        Aethor::Pipeline::Doctor::NextStep.new(action: "aethor up", purpose: "stops it and starts the stack of shop"),
      )
    end
  end
end
