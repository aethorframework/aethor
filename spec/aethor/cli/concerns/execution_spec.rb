# frozen_string_literal: true

require "aethor/cli/concerns/execution"

# A failed interactor ends the command: with its message, or quietly when the interactor showed it.
RSpec.describe Aethor::Cli::Concerns::Execution do
  subject(:command) { host.new }

  let(:unreported) { Interactor::Context.new(error: "workspace.yml is missing") }
  let(:reported) { Interactor::Context.new(error: "unable to exec into app", reported: true) }

  let(:host) do
    Class.new do
      include Aethor::Cli::Concerns::Execution

      def abort_for(result) = abort_failed_interactor(result)
    end
  end

  it "raises the message of a failure nothing printed" do
    expect { command.abort_for(unreported) }.to raise_error(Thor::Error, "workspace.yml is missing")
  end

  it "exits with status 1 for a failure the interactor showed, without a second copy" do
    expect { command.abort_for(reported) }.to raise_error(an_instance_of(SystemExit).and(having_attributes(status: 1)))
  end

  it "exits when the failure has no message" do
    expect { command.abort_for(Interactor::Context.new) }.to raise_error(SystemExit)
  end

  context "when the interactor halts" do
    let(:runner) do
      Class.new do
        include Aethor::Cli::Concerns::Execution

        attr_reader :shell, :prompt

        def initialize
          @shell = Thor::Shell::Basic.new
          @prompt = TTY::Prompt.new
        end

        def options = {}

        def parent_options = nil
      end.new
    end

    let(:halting) do
      Class.new(Aethor::Interactors::Base) do
        def call = halt
      end
    end

    it "returns the halted result without exiting" do
      expect(runner.run_interactor(halting)).to have_attributes(halted: true)
    end
  end
end
