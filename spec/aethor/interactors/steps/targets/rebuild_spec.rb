# frozen_string_literal: true

require "aethor/interactors/steps/targets/rebuild"

RSpec.describe Aethor::Interactors::Steps::Targets::Rebuild do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil, say: nil) }
  let(:target) { Struct.new(:name, :report, :rebuild).new("docs", nil, report) }

  let(:report) do
    Aethor::Extensions::TargetReport.new(state: :current, summary: "Docs site is current", healthy: true)
  end

  def rebuild
    described_class.call(shell:, target:)
  end

  it "prints the report the rebuild returns" do
    rebuild
    expect(shell).to have_received(:say_status).with(:current, "Docs site is current", :green)
  end

  it "succeeds when the rebuilt target is healthy" do
    expect(rebuild).to be_success
  end

  context "with a target that cannot be rebuilt" do
    let(:target) { Struct.new(:name, :report).new("edge", nil) }

    it "says so with its name" do
      rebuild
      expect(shell).to have_received(:say_status).with(:error, "edge cannot be rebuilt", :red)
    end

    it "fails" do
      expect(rebuild).to be_failure
    end
  end
end
