# frozen_string_literal: true

require "aethor/interactors/commands/local/logs"

RSpec.describe Aethor::Interactors::Commands::Local::Logs do
  let(:shell) { instance_double(Thor::Shell::Basic, say: nil, say_status: nil) }
  let(:stack) { Aethor::Pipeline::Runtime::PlatformStack }
  let(:outcome) { [:ok, "log output"] }
  let(:follow) { true }
  let(:result) { described_class.call(shell:, service: "web", follow:) }

  before do
    allow(stack).to receive_messages(logs: outcome, runtime_name: "docker")
  end

  describe "follow mode (default)" do
    before do
      result
    end

    it { expect(result).to be_success }

    it "follows the logs of the service" do
      expect(stack).to have_received(:logs).with(service: "web", mode: :follow)
    end

    it "prints nothing itself" do
      expect(shell).not_to have_received(:say)
    end
  end

  it "treats an unset follow as follow mode" do
    described_class.call(shell:, service: nil)
    expect(stack).to have_received(:logs).with(service: nil, mode: :follow)
  end

  context "when follow is false" do
    let(:follow) { false }

    before do
      result
    end

    it { expect(result).to be_success }

    it "requests a snapshot" do
      expect(stack).to have_received(:logs).with(service: "web", mode: :snapshot)
    end

    it "reports the stack logs status" do
      expect(shell).to have_received(:say_status).with(:ok, "docker stack logs", :green)
    end

    it "prints the captured output" do
      expect(shell).to have_received(:say).with("log output")
    end
  end

  context "when the artifact is missing" do
    let(:outcome) { :missing }

    before do
      result
    end

    it { expect(result).to be_success }

    it "says in one line that nothing runs yet and how to start it" do
      expect(shell).to have_received(:say_status)
        .with(:warn, "Nothing is running yet, so there are no logs: aethor up starts the workspace.", :yellow).once
    end

    it "says nothing else" do
      expect(shell).to have_received(:say_status).once
    end
  end

  context "when the runtime is unavailable" do
    let(:outcome) { :unavailable }

    it { expect(result).to be_failure }

    it "fails with the unavailable error" do
      expect(result.error).to eq(I18n.t("interactors.concerns.compose_artifact.unavailable", name: "docker"))
    end
  end

  context "when compose fails" do
    let(:outcome) { :failed }

    it { expect(result).to be_failure }

    it "fails with the logs error" do
      expect(result.error).to eq(I18n.t("interactors.commands.local.logs.fail_error"))
    end

    it "reports the error status" do
      result
      expect(shell).to have_received(:say_status).with(:error, anything, :red)
    end
  end
end
