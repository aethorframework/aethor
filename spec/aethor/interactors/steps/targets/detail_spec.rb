# frozen_string_literal: true

require "aethor/interactors/steps/targets/detail"

RSpec.describe Aethor::Interactors::Steps::Targets::Detail do
  let(:healthy) { true }
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil, say: nil) }
  let(:target) { Struct.new(:name, :report).new("docs", report) }

  let(:report) do
    Aethor::Extensions::TargetReport.new(
      state: :stale,
      summary: "Docs site is out of date",
      details: ["changed: v1"],
      healthy:,
    )
  end

  def status
    described_class.call(shell:, target:)
  end

  it "says the target's state and summary" do
    status
    expect(shell).to have_received(:say_status).with(:stale, "Docs site is out of date", :green)
  end

  it "prints its detail indented" do
    status
    expect(shell).to have_received(:say).with("  changed: v1")
  end

  it "succeeds while it is healthy" do
    expect(status).to be_success
  end

  context "when it is not healthy" do
    let(:healthy) { false }

    it "says it in yellow" do
      status
      expect(shell).to have_received(:say_status).with(:stale, "Docs site is out of date", :yellow)
    end

    it "fails, so the command exits 1" do
      expect(status).to be_failure
    end
  end
end
