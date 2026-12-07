# frozen_string_literal: true

require "aethor/presenters/guidance/runtime_trust"

RSpec.describe Aethor::Presenters::Guidance::RuntimeTrust do
  let(:guidance) { Aethor::Host::RuntimeTrustGuidance }

  before do
    allow(guidance).to receive_messages(tool_name: "mise", untrusted_paths: %w[/a /b])
    allow(guidance).to receive(:trust_command) { |path| "mise trust #{path}" }
  end

  it "counts the configs in the consent line" do
    expect(described_class.consent_item).to eq("Trust the mise configs of 2 workspace repos so Ruby can install")
  end

  it "says what was skipped" do
    expect(described_class.declined_message).to start_with("Skipped mise trust;")
  end

  it "prints the command that trusts a path" do
    expect(described_class.remediation_message("/a")).to eq("Trust with: mise trust /a")
  end
end
