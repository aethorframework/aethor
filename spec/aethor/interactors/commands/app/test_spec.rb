# frozen_string_literal: true

require "aethor/interactors/commands/app/test"

RSpec.describe Aethor::Interactors::Commands::App::Test do
  let(:shell) { instance_double(Thor::Shell::Basic, say: nil, say_status: nil) }
  let(:runner) { Aethor::Support::ProcessRunner }
  let(:helper) { true }
  let(:streamed) { true }

  let(:result) do
    described_class.call(shell:, service: "cart", checkout_path: "/work/cart", rspec_args: %w[--fail-fast])
  end

  before do
    allow(File).to receive(:file?).with("/work/cart/script/helpers/container_rspec.sh").and_return(helper)
    allow(runner).to receive(:stream).and_return(streamed)
  end

  context "when the helper exists and RSpec passes" do
    it { expect(result).to be_success }

    it "runs the helper in the checkout with the RSpec arguments" do
      result
      expect(runner)
        .to have_received(:stream)
        .with("bash", "script/helpers/container_rspec.sh", "--fail-fast", chdir: "/work/cart")
    end
  end

  context "when the checkout has no helper" do
    let(:helper) { false }

    it "fails with the missing helper error" do
      expect(result.error).to eq(I18n.t("interactors.commands.app.test.fail_missing_helper", service: "cart"))
    end

    it "does not run RSpec" do
      result
      expect(runner).not_to have_received(:stream)
    end
  end

  context "when RSpec fails" do
    let(:streamed) { false }

    it "fails with the test error" do
      expect(result.error).to eq(I18n.t("interactors.commands.app.test.fail_error", service: "cart"))
    end

    it "reports the failure" do
      expect(shell).to have_received(:say_status).with(:error, anything, :red) if result
    end
  end
end
