# frozen_string_literal: true

RSpec.describe Aethor::Interactors::Steps::SelfUpdate::GemUpdate do
  subject(:updater) { described_class.new(runner:, ruby: "/rubies/3.4/bin/ruby", bindir: "/rubies/3.4/bin") }

  let(:capture_class) { Aethor::Support::ProcessRunner::CaptureResult }
  let(:capture) { capture_class.new(success: true, stdout: "Updating aethor\n", stderr: "") }
  let(:runner) { class_double(Aethor::Support::ProcessRunner, capture:, call: true) }

  it "runs the gem command of the running Ruby with the names in order" do
    updater.call(%w[sample-a aethor])
    expect(runner).to have_received(:capture)
      .with("/rubies/3.4/bin/ruby", "/rubies/3.4/bin/gem", "update", "sample-a", "aethor")
  end

  it "reports a successful update" do
    expect(updater.call(["aethor"]).status).to eq(:updated)
  end

  it "keeps the command output" do
    expect(updater.call(["aethor"]).output).to eq("Updating aethor\n")
  end

  context "when the gem directory is not writable" do
    let(:capture) do
      capture_class.new(success: false, stdout: "", stderr: "ERROR: While executing gem ... (Gem::FilePermissionError)")
    end

    it "reports permission_denied" do
      expect(updater.call(["aethor"]).status).to eq(:permission_denied)
    end
  end

  context "when the update fails otherwise" do
    let(:capture) { capture_class.new(success: false, stdout: "", stderr: "ERROR: something else") }

    it "reports failed" do
      expect(updater.call(["aethor"]).status).to eq(:failed)
    end
  end

  it "does not treat a Ruby no runtime manager installed as managed" do
    expect(updater).not_to be_managed_ruby
  end

  context "with a Ruby installed by mise" do
    subject(:managed) do
      described_class.new(runner:, ruby: "/home/u/.local/share/mise/installs/ruby/3.4/bin/ruby", bindir: "/x")
    end

    it { is_expected.to be_managed_ruby }

    it "runs mise reshim" do
      managed.reshim
      expect(runner).to have_received(:call).with("mise", "reshim")
    end
  end
end
