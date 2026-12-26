# frozen_string_literal: true

require "aethor/adapters/runtime/docker"

RSpec.describe Aethor::Adapters::Runtime::Docker::SocketGuidance do
  let(:engine) { Aethor::Adapters::Runtime::Docker::DockerEngine }

  let(:denied) do
    Aethor::Pipeline::Runtime::AvailabilityResult.unavailable(
      reason: :daemon_permission_denied,
      message: "denied",
      resolution: [],
    )
  end

  describe ".consent_needed?" do
    it "is needed on Linux when the socket is denied" do
      allow(Aethor::Support::HostOs).to receive(:os_key).and_return(:linux)
      allow(engine).to receive(:availability).and_return(denied)
      expect(described_class).to be_consent_needed
    end

    it "is never needed on macOS" do
      allow(Aethor::Support::HostOs).to receive(:os_key).and_return(:macos)
      expect(described_class).not_to be_consent_needed
    end
  end

  describe ".apply_group" do
    it "does nothing for a member of the group" do
      allow(described_class).to receive(:group_member?).and_return(true)
      expect(described_class.apply_group).to eq(:already_member)
    end
  end

  describe ".message" do
    it "has the words of each answer" do
      expect(described_class::MESSAGES.map { |key| described_class.message(key) }).to all(be_a(String))
    end
  end

  describe ".next_steps" do
    it "ends with the doctor" do
      expect(described_class.next_steps.last).to include("aethor doctor")
    end
  end
end
