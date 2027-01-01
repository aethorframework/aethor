# frozen_string_literal: true

require "aethor/boot/community"

RSpec.describe Aethor::Pipeline::Doctor::Checks::RenderDrift do
  subject(:finding) { described_class.call }

  let(:rendered) { true }
  let(:moved) { [] }
  let(:path) { instance_double(Pathname, file?: rendered) }

  before do
    allow(Aethor::Pipeline::Runtime::Discovery).to receive(:default_compose_path).and_return(path)
    allow(Aethor::Pipeline::Runtime::RenderInputs).to receive(:changed).with(path).and_return(moved)
  end

  it "is ok while the render is up to date" do
    expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
  end

  it "belongs to the containers" do
    expect(described_class.section).to eq(:containers)
  end

  context "when inputs moved since the render" do
    let(:moved) { %w[.aethor/workspace.yml host.yml] }

    it { expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_WARNING) }

    it "names them" do
      expect(finding.message).to eq("The rendered stack is older than .aethor/workspace.yml, host.yml")
    end

    it "asks to render it again" do
      expect(finding.next_steps.map(&:action)).to eq(["aethor up"])
    end
  end

  context "when the stack is not rendered yet" do
    let(:rendered) { false }

    it "is ok, with nothing to compare" do
      expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
    end
  end
end
