# frozen_string_literal: true

require "aethor/interactors/concerns/port_conflict_report"

RSpec.describe Aethor::Interactors::Concerns::PortConflictReport do
  subject(:reporter) { host.new }

  let(:conflicts) do
    [Aethor::Pipeline::Runtime::PortConflicts::Conflict.new(port: 80, container: "workspace-traefik-1")]
  end

  let(:host) do
    Class.new do
      include Aethor::Interactors::Concerns::PortConflictReport

      attr_reader :said

      def initialize
        @said = []
      end

      def say_status(*args)
        said << args
      end

      public :report_port_conflicts
    end
  end

  before do
    allow(Aethor::Pipeline::Runtime::PortConflicts).to receive(:of_platform_stack).and_return(conflicts)
  end

  context "when a container holds a port" do
    before do
      reporter.report_port_conflicts
    end

    it "says the port and the container" do
      expect(reporter.said.first.first(2))
        .to eq([:error, "Port 80 of this machine is in use by the container workspace-traefik-1."])
    end

    it "then says how to free it" do
      expect(reporter.said.last.first).to eq(:warn)
    end
  end

  context "when nothing holds a port" do
    let(:conflicts) { [] }

    it "reports nothing" do
      expect(reporter.report_port_conflicts).to be(false)
    end
  end
end
