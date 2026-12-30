# frozen_string_literal: true

require "aethor/cli/concerns/node_refusal"

RSpec.describe Aethor::Cli::Concerns::NodeRefusal do
  let(:nodes) { Aethor::Workspace::Apps::NodeResolver }

  before do
    allow(Aethor::Workspace::Apps::AppResolver).to receive(:names).and_return(%w[cart orders])
    allow(nodes).to receive_messages(services: %w[postgres redis], providers: %w[jaeger otel])
  end

  describe ".message" do
    it "names what workspace.yml lists and what the stack runs when nothing answers to the name" do
      expect(described_class.message(:unknown, "databse")).to eq(
        "Unknown application or capability databse; workspace.yml lists: cart, orders; " \
          "the stack runs: postgres, redis.",
      )
    end

    it "names the modules that provide a capability several provide" do
      expect(described_class.message(:ambiguous_capability, " tracing "))
        .to eq("tracing is provided by several services; name one of: jaeger, otel.")
    end

    it "asks for the providers of the name without the spaces around it" do
      described_class.message(:ambiguous_capability, " tracing ")
      expect(nodes).to have_received(:providers).with("tracing")
    end

    it "says nothing for a refusal the application's messages cover" do
      expect(described_class.message(:ambiguous, "cart")).to be_nil
    end
  end
end
