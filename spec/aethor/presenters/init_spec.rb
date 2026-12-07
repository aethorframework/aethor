# frozen_string_literal: true

require "aethor/presenters/init"
require "aethor/pipeline/doctor/next_step"

RSpec.describe Aethor::Presenters::Init do
  subject(:presenter) do
    described_class.new(
      shell,
      labels: ["Workspace", "This machine"],
      writer: AethorKit::Report::Writer.new(shell, width: 100),
    )
  end

  let(:shell) { RecordingShell.new }
  let(:context) { Interactor::Context.new(shell:) }

  def run_phase(label = "Workspace", &steps)
    presenter.phase(label, context) do
      steps&.call(context.shell)
      "~/acme, profile default"
    end
  end

  def fail_phase(**failure)
    presenter.phase("This machine", context) { say_and_fail(failure) }
  rescue Interactor::Failure
    nil
  end

  def say_and_fail(failure)
    [[:system, "Installing 1 missing tool...", :cyan], [:error, "Installing mkcert... failed.", :red]]
      .each { |line| context.shell.say_status(*line) }
    context.fail!(**failure)
  end

  describe "#phase" do
    it "prints one line for a phase that went well" do
      run_phase { |out| out.say_status(:ok, "Switched to profile default", :green) }
      expect(shell.lines).to eq(["          ok  Workspace     ~/acme, profile default"])
    end

    it "lists the warnings under a phase that went well" do
      run_phase { |out| out.say_status(:warn, "pay has no Dockerfile", :yellow) }
      expect(shell.lines).to eq(
        ["     warning  Workspace     ~/acme, profile default", "#{' ' * 14}- pay has no Dockerfile"],
      )
    end

    it "gives the shell back to the context" do
      run_phase
      expect(context.shell).to be(shell)
    end

    context "when a step fails" do
      let(:said) { ["      system  Installing 1 missing tool...", "       error  Installing mkcert... failed."] }

      before do
        fail_phase(error: "mkcert failed", reported: true)
      end

      it "heads what the steps said with the error line of the phase" do
        expect(shell.lines).to eq(["       error  This machine", *said])
      end

      it "gives the shell back to the context" do
        expect(context.shell).to be(shell)
      end
    end

    it "prints what the steps said when one halts" do
      fail_phase(halted: true)
      expect(shell.lines.first).to eq("      system  Installing 1 missing tool...")
    end

    it "raises the failure again" do
      expect { presenter.phase("Workspace", context) { context.fail!(error: "boom") } }
        .to raise_error(Interactor::Failure)
    end

    it "prints what the steps said before an unexpected error" do
      run_phase { |out| out.say_status(:ok, "Seeded the pack", :green) || raise(ArgumentError) }
    rescue ArgumentError
      expect(shell.lines).to eq(["       error  Workspace", "          ok  Seeded the pack"])
    end
  end

  describe "#started" do
    let(:steps) { [Aethor::Pipeline::Doctor::NextStep.new(action: "aethor status", purpose: "shows what is running")] }

    before do
      allow(AethorKit::Logo).to receive(:lines).and_return(["LOGO   https://apps.localhost", ""])
    end

    it "puts the apps portal beside the logo" do
      presenter.started(steps:, portal: "https://apps.localhost")
      expect(AethorKit::Logo).to have_received(:lines).with(side: ["Apps portal  https://apps.localhost"])
    end

    it "ends with the next steps" do
      presenter.started(steps:, portal: "https://apps.localhost")
      expect(shell.lines).to eq(
        ["", "LOGO   https://apps.localhost", "", "Next steps:", "  1. aethor status  shows what is running"],
      )
    end

    it "writes the apps portal on its own line when the terminal shows no logo" do
      allow(AethorKit::Logo).to receive(:lines).and_return([])
      presenter.started(steps:, portal: "https://apps.localhost")
      expect(shell.lines.first(2)).to eq(["", "Apps portal  https://apps.localhost"])
    end

    it "writes only the next steps with no logo and no portal" do
      allow(AethorKit::Logo).to receive(:lines).and_return([])
      presenter.started(steps:)
      expect(shell.lines.first(2)).to eq(["", "Next steps:"])
    end
  end

  describe "#stopped" do
    it "writes the next steps, with no logo" do
      allow(AethorKit::Logo).to receive(:lines)
      presenter.stopped(steps: [Aethor::Pipeline::Doctor::NextStep.new(action: "aethor up")])
      expect(shell.lines).to eq(["", "Next steps:", "  1. aethor up"])
    end
  end
end
