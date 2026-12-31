# frozen_string_literal: true

require "aethor/interactors/commands/local/status"

RSpec.describe Aethor::Interactors::Commands::Local::Status do
  let(:discovery) { false }

  def frame = Aethor::Interactors::Steps::Stack::Frame

  def status = Aethor::Interactors::Steps::Stack::Status

  def inspect_stage = Aethor::Interactors::Steps::Reconcile::Inspect

  def discover = Aethor::Interactors::Steps::Stack::Discover

  before do
    [frame, status, inspect_stage, discover].each { |step| allow(step).to receive(:call!) }
    allow(Aethor::Interactors::Concerns::DiscoveryGate).to receive(:enabled?).and_return(discovery)
  end

  context "without -v" do
    before do
      described_class.call(service: nil)
    end

    it "prints the frame of the workspace" do
      expect(frame).to have_received(:call!)
    end

    it "does not print the observed resources" do
      expect(inspect_stage).not_to have_received(:call!)
    end
  end

  context "with one service" do
    before do
      described_class.call(service: "cart")
    end

    it "prints the table of that service" do
      expect(status).to have_received(:call!)
    end

    it "prints no frame" do
      expect(frame).not_to have_received(:call!)
    end
  end

  context "with -v" do
    before do
      described_class.call(service: nil, options: { verbose: true })
    end

    it "prints the observed resources" do
      expect(inspect_stage).to have_received(:call!)
    end

    it "skips the service catalog while discovery is off" do
      expect(discover).not_to have_received(:call!)
    end
  end

  context "with -v and discovery enabled" do
    let(:discovery) { true }

    it "prints the service catalog" do
      described_class.call(service: nil, options: { verbose: true })
      expect(discover).to have_received(:call!)
    end
  end

  context "with -v and one application" do
    it "prints only that application's status" do
      described_class.call(service: "cart", options: { verbose: true })
      expect(inspect_stage).not_to have_received(:call!)
    end
  end

  context "when the frame fails" do
    before do
      allow(frame).to receive(:call!) { |context| context.fail!(error: "status failed") }
    end

    it "does not print the observed resources" do
      described_class.call(service: nil, options: { verbose: true })
      expect(inspect_stage).not_to have_received(:call!)
    end
  end
end
