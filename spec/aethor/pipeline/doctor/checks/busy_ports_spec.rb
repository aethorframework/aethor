# frozen_string_literal: true

require "aethor/boot/community"

RSpec.describe Aethor::Pipeline::Doctor::Checks::BusyPorts do
  subject(:finding) { described_class.call }

  let(:conflicts) { [] }

  before do
    allow(Aethor::Pipeline::Runtime::PortConflicts).to receive(:of_platform_stack).and_return(conflicts)
  end

  it "is ok when no other container holds a port of the stack" do
    expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
  end

  it "belongs to the containers" do
    expect(described_class.section).to eq(:containers)
  end

  context "when other containers hold ports of the stack" do
    let(:conflicts) do
      conflict = Aethor::Pipeline::Runtime::PortConflicts::Conflict
      [conflict.new(port: 80, container: "shop-traefik-1"), conflict.new(port: 443, container: "shop-traefik-1")]
    end

    it { expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_ERROR) }

    it "names each port and its container" do
      expect(finding.message).to end_with("cannot start: 80 (shop-traefik-1), 443 (shop-traefik-1)")
    end

    it "asks to stop them, then to start the stack" do
      expect(finding.next_steps.map(&:action)).to eq(["aethor down", "aethor up"])
    end
  end
end
