# frozen_string_literal: true

require "aethor/interactors/steps/stack/remove_service"

RSpec.describe Aethor::Interactors::Steps::Stack::RemoveService do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:session) { instance_double(AethorKit::Spinner::Session, map_outcome: nil) }
  let(:available) { true }
  let(:outcome) { :removed }
  let(:result) { described_class.call(shell:, service: "pay", spinner_factory: ->(*) {}) }

  def stack = Aethor::Pipeline::Runtime::PlatformStack

  before do
    allow(stack).to receive_messages(available?: available, remove: outcome)
    allow(AethorKit::Spinner::Session).to receive(:new).and_return(session)
    allow(AethorKit::FailureOutput).to receive(:release)
  end

  it "removes the container of the service" do
    result
    expect(stack).to have_received(:remove).with(service: "pay")
  end

  it "reports the container removed" do
    result
    expect(session)
      .to have_received(:map_outcome)
      .with(:removed, { removed: [:success, "pay container removed."] }, fallback: anything)
  end

  context "when the container was not removed" do
    let(:outcome) { :failed }

    it "warns and goes on" do
      result
      expect(session)
        .to have_received(:map_outcome)
        .with(:failed, anything, fallback: [:warn, "pay container not removed; it may not exist."])
    end

    it "does not fail the verb" do
      expect(result).to be_success
    end
  end

  context "without a running container engine" do
    let(:available) { false }

    it "touches nothing" do
      result
      expect(stack).not_to have_received(:remove)
    end

    it "says there is no container" do
      result
      expect(shell).to have_received(:say_status).with(:ok, /pay has no container to remove/, :green)
    end
  end
end
