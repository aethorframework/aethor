# frozen_string_literal: true

require "tmpdir"
require "fileutils"
require "aethor/workspace/apps/contract/standardize/aethorify_new"

RSpec.describe Aethor::Workspace::Apps::Contract::Standardize::AethorifyNew do
  describe ".argv" do
    it "creates the app by its directory name" do
      expect(described_class.argv("/work/shop/orders")).to eq(%w[aethorify new orders])
    end

    it "passes extra options through" do
      expect(described_class.argv("/work/shop/orders", "--verbose")).to eq(%w[aethorify new orders --verbose])
    end
  end

  describe ".chdir" do
    it "runs next to the existing clones" do
      expect(described_class.chdir("/work/shop/orders")).to eq("/work/shop")
    end
  end

  describe ".ready_error" do
    let(:bin_dir) { Dir.mktmpdir("aethorify-path-") }
    let(:aethorify) { File.join(bin_dir, "aethorify") }

    let(:capture_result) do
      Aethor::Support::ProcessRunner::CaptureResult.new(success: true, stdout: RUBY_VERSION, stderr: "")
    end

    before do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with("PATH", "").and_return(bin_dir)
    end

    after do
      FileUtils.remove_entry(bin_dir)
    end

    it "reports a missing aethorify" do
      expect(described_class.ready_error).to eq(:missing_aethorify)
    end

    context "with an executable aethorify on PATH" do
      before do
        FileUtils.touch(aethorify)
        FileUtils.chmod(0o755, aethorify)
        allow(Aethor::Support::ProcessRunner).to receive(:capture).and_return(capture_result)
        allow(Aethor::Support::RubyVersion).to receive(:read).and_return(RUBY_VERSION)
      end

      it "does not ask for rails, which aethorify handles itself" do
        expect(described_class.ready_error).to be_nil
      end
    end
  end
end
