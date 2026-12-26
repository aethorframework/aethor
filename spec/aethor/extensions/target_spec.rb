# frozen_string_literal: true

require "aethor/extensions/target"

RSpec.describe Aethor::Extensions::Target do
  let(:target) { Struct.new(:name, :report).new("edge", nil) }

  describe ".validate" do
    it "returns a target that answers name and report" do
      expect(described_class.validate(target)).to be(target)
    end

    it "refuses one that does not answer report" do
      expect { described_class.validate(Struct.new(:name).new("edge")) }
        .to raise_error(Aethor::Extensions::Error, /must respond to name and report/)
    end

    it "refuses a name that is not a lowercase word" do
      expect { described_class.validate(Struct.new(:name, :report).new("Edge site", nil)) }
        .to raise_error(Aethor::Extensions::Error, /invalid target name "Edge site"/)
    end
  end

  describe ".rebuildable?" do
    it "is false for a target with no rebuild" do
      expect(described_class.rebuildable?(target)).to be(false)
    end

    it "is true for one that answers rebuild" do
      expect(described_class.rebuildable?(Struct.new(:name, :report, :rebuild).new("docs", nil, nil))).to be(true)
    end
  end

  describe Aethor::Extensions::TargetReport do
    subject(:report) { described_class.new(state: :running, summary: "The edge runs", healthy: true) }

    it "has no detail by default" do
      expect(report.details).to eq([])
    end

    it "indents its detail" do
      expect(report.with(details: ["alpha.localhost"]).detail_lines).to eq(["  alpha.localhost"])
    end

    it "prints no failure while healthy" do
      expect(report.printout.last).to be_nil
    end

    it "prints its summary as the failure when not" do
      expect(report.with(healthy: false).printout.last).to eq("The edge runs")
    end

    it "makes a green status line while healthy" do
      expect(report.status_line).to eq([:running, "The edge runs", :green])
    end

    it "makes a yellow one when not" do
      expect(report.with(healthy: false).status_line).to eq([:running, "The edge runs", :yellow])
    end
  end
end
