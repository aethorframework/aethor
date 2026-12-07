# frozen_string_literal: true

require "aethor/interactors/commands/app/exec"

RSpec.describe Aethor::Interactors::Commands::App::Exec do
  let(:shell) { instance_double(Thor::Shell::Basic, say: nil, say_status: nil) }
  let(:stack) { Aethor::Pipeline::Runtime::PlatformStack }
  let(:outcome) { :ok }
  let(:result) { described_class.call(shell:, service: "cart", command: %w[bin/rails db:migrate]) }
  let(:scope) { "interactors.commands.app.exec" }

  before do
    allow(stack).to receive_messages(exec: outcome, runtime_name: "docker")
  end

  context "when the command succeeds" do
    it { expect(result).to be_success }

    it "runs the command through a non-interactive compose exec" do
      result
      expect(stack).to have_received(:exec).with(service: "cart", command: %w[bin/rails db:migrate])
    end
  end

  context "when the artifact is missing" do
    let(:outcome) { :missing }

    it { expect(result).to be_success }

    it "warns" do
      result
      expect(shell).to have_received(:say_status).with(:warn, anything, :yellow).at_least(:once)
    end
  end

  context "when the runtime is unavailable" do
    let(:outcome) { :unavailable }

    it "fails with the unavailable error" do
      expect(result.error).to eq(I18n.t("interactors.concerns.compose_artifact.unavailable", name: "docker"))
    end
  end

  context "when compose fails" do
    let(:outcome) { :failed }

    it "fails with the command error" do
      expect(result.error).to eq(I18n.t("#{scope}.fail_error", service: "cart"))
    end

    it "reports the failure without a second message" do
      expect(result.reported).to be(true)
    end
  end
end
