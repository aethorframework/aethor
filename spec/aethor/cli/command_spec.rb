# frozen_string_literal: true

require "aethor/cli/command"

RSpec.describe Aethor::Cli::Command do
  let(:failing) do
    Class.new(described_class) do
      class << self
        def name = "FailingCommand"
      end

      desc "resolve", "fails the way a broken pack does"
      def resolve = raise(Aethor::Pipeline::Resolution::ResolutionError, ["workstation.yml is no longer read"])

      desc "load", "fails the way an invalid pack file does"
      def load = raise(Aethor::Pipeline::Pack::ValidationError, ["apiVersion is missing"])
    end
  end

  def run(verb)
    failing.new.invoke(verb)
  end

  describe "#invoke_command" do
    it "ends a verb with the message of a resolution error nothing handled" do
      expect { run(:resolve) }.to raise_error(Thor::Error, "workstation.yml is no longer read")
    end

    it "ends a verb with the message of a pack error nothing handled" do
      expect { run(:load) }.to raise_error(Thor::Error, "apiVersion is missing")
    end
  end
end
