# frozen_string_literal: true

require "aethor/interactors/commands/local/down"

RSpec.describe Aethor::Interactors::Commands::Local::Down do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil, say: nil) }
  let(:session) { instance_double(AethorKit::Spinner::Session, conclude: nil) }

  def stack = Aethor::Pipeline::Runtime::PlatformStack

  def run(service = nil)
    described_class.call(shell:, service:, spinner_factory: ->(_message) {})
  end

  before do
    allow(stack).to receive_messages(available?: true, stop: :stopped, runtime_name: "docker")
    allow(AethorKit::Spinner::Session).to receive(:new).and_return(session)
    allow(Aethor::Support::Verbosity).to receive(:enabled?).and_return(true)
  end

  context "when stopping the whole stack" do
    before do
      run
    end

    it "stops every service" do
      expect(stack).to have_received(:stop).with(service: nil)
    end

    it "reports the stack stopped" do
      expect(session).to have_received(:conclude).with(true, "Local stack stopped.", failure: :error)
    end
  end

  context "when stopping one service" do
    before do
      run("cart")
    end

    it "stops only that service" do
      expect(stack).to have_received(:stop).with(service: "cart")
    end

    it "reports the service stopped" do
      expect(session).to have_received(:conclude).with(true, "Service cart stopped.", failure: :error)
    end
  end

  context "when compose fails to stop" do
    before do
      allow(stack).to receive(:stop).and_return(:failed)
    end

    it "fails with the reported stop error" do
      expect(run).to have_attributes(error: "unable to stop local stack", reported: true)
    end

    it "reports the failure on the spinner" do
      run
      expect(session).to have_received(:conclude).with(false, "Unable to stop local stack.", failure: :error)
    end
  end

  context "with --remove for the whole stack" do
    before do
      allow(stack).to receive(:down).and_return(:removed)
      described_class.call(shell:, service: nil, options: { remove: true }, spinner_factory: ->(_message) {})
    end

    it "removes the containers and the network of the stack" do
      expect(stack).to have_received(:down)
    end

    it "does not only stop them" do
      expect(stack).not_to have_received(:stop)
    end

    it "reports the stack removed" do
      expect(session)
        .to have_received(:conclude).with(true, "Local stack removed (its volumes stay).", failure: :error)
    end
  end

  context "with --remove for one service" do
    before do
      allow(stack).to receive(:remove).and_return(:removed)
      described_class.call(shell:, service: "cart", options: { remove: true }, spinner_factory: ->(_message) {})
    end

    it "removes the container of that service" do
      expect(stack).to have_received(:remove).with(service: "cart")
    end

    it "reports the service removed" do
      expect(session)
        .to have_received(:conclude).with(true, "Service cart removed (its volumes stay).", failure: :error)
    end
  end

  context "when compose fails to remove the stack" do
    let(:result) do
      described_class.call(shell:, service: nil, options: { remove: true }, spinner_factory: ->(_message) {})
    end

    before do
      allow(stack).to receive(:down).and_return(:failed)
    end

    it "fails with the reported remove error" do
      expect(result).to have_attributes(error: "unable to remove local stack", reported: true)
    end

    it "reports the failure on the spinner" do
      result
      expect(session).to have_received(:conclude)
        .with(false, "Unable to remove the containers of the local stack.", failure: :error)
    end
  end

  context "when the runtime is unavailable" do
    before do
      allow(stack).to receive(:available?).and_return(false)
    end

    it "fails with the unavailable error" do
      expect(run.error).to eq(I18n.t("interactors.concerns.compose_artifact.unavailable", name: "docker"))
    end

    it "does not stop anything" do
      run
      expect(stack).not_to have_received(:stop)
    end
  end

  it_behaves_like "a verb that holds the workspace lock" do
    let(:act) { -> { run } }
    let(:writer) { stack }
    let(:write) { :stop }
  end

  context "when it takes the locks of one service" do
    let(:act) { -> { run("cart") } }

    it_behaves_like "a verb that takes the lock", level: :node, name: "cart", mode: :exclusive
    it_behaves_like "a verb that takes the lock", level: :definition, mode: :shared
  end
end
