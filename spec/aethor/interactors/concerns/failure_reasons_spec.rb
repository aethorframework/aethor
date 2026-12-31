# frozen_string_literal: true

require "aethor/interactors/concerns/failure_reasons"

RSpec.describe Aethor::Interactors::Concerns::FailureReasons do
  subject(:reporter) { host.new }

  let(:host) do
    Class.new do
      include Aethor::Interactors::Concerns::FailureReasons

      attr_reader :said

      def initialize
        @said = []
      end

      def say_status(*args)
        said << args
      end

      public :report_failure_reasons
    end
  end

  after do
    Aethor::Pipeline::Runtime::FailureReport.take
  end

  context "when a stack listener refused the action" do
    before do
      Aethor::Pipeline::Runtime::FailureReport.watch do
        raise Aethor::Pipeline::Networking::NetworkingError, ["The edge did not start."]
      end
    end

    it "says why, as an error" do
      reporter.report_failure_reasons
      expect(reporter.said).to eq([[:error, "The edge did not start.", :red]])
    end

    it "says it had a reason" do
      expect(reporter.report_failure_reasons).to be(true)
    end
  end

  context "without a reason" do
    it "says nothing" do
      expect(reporter.report_failure_reasons).to be(false)
    end
  end
end
