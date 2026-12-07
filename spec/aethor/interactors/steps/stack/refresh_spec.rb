# frozen_string_literal: true

require "aethor/interactors/steps/stack/refresh"

RSpec.describe Aethor::Interactors::Steps::Stack::Refresh do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:session) { instance_double(AethorKit::Spinner::Session, map_outcome: nil) }
  let(:available) { true }
  let(:outcome) { :refreshed }
  let(:result) { described_class.call(shell:, spinner_factory: ->(*) {}) }

  def stack = Aethor::Pipeline::Runtime::PlatformStack

  before do
    allow(stack).to receive_messages(available?: available, refresh: outcome)
    allow(AethorKit::Spinner::Session).to receive(:new).and_return(session)
    allow(AethorKit::FailureOutput).to receive(:release)
  end

  it "renders the stack again" do
    result
    expect(stack).to have_received(:refresh)
  end

  it "reports it" do
    result
    expect(session)
      .to have_received(:map_outcome)
      .with(:refreshed, { refreshed: [:success, "stack rendered again."] }, fallback: anything)
  end

  context "when it fails" do
    let(:outcome) { :failed }

    it "warns with what to run" do
      result
      expect(session)
        .to have_received(:map_outcome)
        .with(:failed, anything, fallback: [:warn, "stack not rendered; aethor up renders it."])
    end
  end

  context "without a running container engine" do
    let(:available) { false }

    it "renders nothing" do
      result
      expect(stack).not_to have_received(:refresh)
    end
  end
end
