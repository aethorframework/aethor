# frozen_string_literal: true

require "aethor/pipeline/runtime/failure_report"

RSpec.describe Aethor::Pipeline::Runtime::FailureReport do
  after do
    described_class.take
  end

  describe ".watch" do
    it "gives what the action gave" do
      expect(described_class.watch { :started }).to eq(:started)
    end

    it "keeps nothing when nothing refused" do
      described_class.watch { :started }
      expect(described_class.take).to eq([])
    end

    it "fails when a stack listener refuses" do
      expect(described_class.watch { raise Aethor::Pipeline::Networking::NetworkingError, %w[one two] }).to eq(:failed)
    end

    it "keeps each message of the listener" do
      described_class.watch { raise Aethor::Pipeline::Networking::NetworkingError, %w[one two] }
      expect(described_class.take).to eq(%w[one two])
    end

    it "keeps what a render refused with" do
      described_class.watch { raise Aethor::Pipeline::Rendering::RenderError, "no render" }
      expect(described_class.take).to eq(["no render"])
    end

    it "forgets what an earlier action was refused with" do
      described_class.watch { raise Aethor::Pipeline::Rendering::RenderError, "earlier" }
      described_class.watch { :failed }
      expect(described_class.take).to eq([])
    end

    it "lets any other error through" do
      expect { described_class.watch { raise ArgumentError } }.to raise_error(ArgumentError)
    end
  end

  describe ".take" do
    it "clears the reasons" do
      described_class.watch { raise Aethor::Pipeline::Rendering::RenderError, "once" }
      described_class.take
      expect(described_class.take).to eq([])
    end
  end
end
