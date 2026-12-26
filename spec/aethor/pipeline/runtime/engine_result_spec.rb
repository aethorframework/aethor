# frozen_string_literal: true

require "aethor/pipeline/runtime/result"
require "aethor/pipeline/runtime/engine_result"

RSpec.describe Aethor::Pipeline::Runtime::EngineResult do
  subject(:result) { described_class.new(status: :skipped, probe:) }

  let(:probe) do
    Aethor::Pipeline::Runtime::AvailabilityResult.unavailable(
      reason: :daemon,
      message: "Down.",
      resolution: ["Start it."],
    )
  end

  describe "#resolution_steps" do
    it { expect(result.resolution_steps).to eq(["Start it."]) }

    it "has no steps without a probe" do
      expect(described_class.new(status: :not_applicable, probe: nil).resolution_steps).to eq([])
    end
  end

  describe "#announce_resolution_steps" do
    it { expect(result.announce_resolution_steps).to eq(["Start it."]) }

    it "withholds the steps when the socket is not readable" do
      expect(described_class.new(status: :permission_denied, probe:).announce_resolution_steps).to eq([])
    end
  end

  describe "#warning_message" do
    it "names the runtime and the probe's message" do
      failed = described_class.new(status: :failed, probe:)
      expect(failed.warning_message("interactors.concerns.engine_ensure", runtime: "Podman"))
        .to eq("The Podman engine did not start: Down.")
    end
  end
end
