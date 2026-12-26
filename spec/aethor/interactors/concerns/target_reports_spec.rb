# frozen_string_literal: true

require "aethor/interactors/base"
require "aethor/interactors/concerns/target_reports"
require "aethor/extensions/target"

RSpec.describe Aethor::Interactors::Concerns::TargetReports do
  let(:healthy) { true }
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil, say: nil) }

  let(:printer) do
    report = Aethor::Extensions::TargetReport.new(
      state: :running,
      summary: "The edge runs",
      healthy:,
      details: ["cart.localhost"],
    )
    Class.new(Aethor::Interactors::Base) do
      include Aethor::Interactors::Concerns::TargetReports

      define_method(:call) { say_target_report(report) }
    end
  end

  describe "#say_target_report" do
    it "says the status line" do
      printer.call(shell:)
      expect(shell).to have_received(:say_status).with(:running, "The edge runs", :green)
    end

    it "says the detail indented" do
      printer.call(shell:)
      expect(shell).to have_received(:say).with("  cart.localhost")
    end

    context "when the target is not healthy" do
      let(:healthy) { false }

      it "fails with its summary" do
        expect(printer.call(shell:).error).to eq("The edge runs")
      end
    end
  end
end
