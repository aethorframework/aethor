# frozen_string_literal: true

require "json"
require "aethor/workspace/apps/contract/standardize/aethorify_init"

RSpec.describe Aethor::Workspace::Apps::Contract::Standardize::AethorifyInit do
  let(:runner) { Aethor::Support::ProcessRunner }
  let(:path) { "/work/shop/orders" }
  let(:result_class) { Aethor::Support::ProcessRunner::CaptureResult }

  let(:document) do
    {
      version: 1,
      adapters: [
        { adapter: "container/docker", status: "missing", changes: [{ path: "Dockerfile.dev", action: "update" }] },
        { adapter: "ruby/mise", status: "present", changes: [] },
        { adapter: "guides/agents", status: "missing", changes: [] },
      ],
      warnings: [],
    }
  end

  def captured(stdout: JSON.generate(document))
    result_class.new(success: true, stdout:, stderr: "")
  end

  def failed(stderr)
    result_class.new(success: false, stdout: "", stderr:)
  end

  def answer
    described_class.call(path)
  end

  describe ".call" do
    context "when aethorify reports gaps" do
      before do
        allow(runner).to receive(:capture).and_return(captured)
      end

      it "returns the adapters it would still apply" do
        expect(answer.adapters).to eq(%w[container/docker guides/agents])
      end

      it "has nothing unchecked" do
        expect(answer.unchecked).to be_nil
      end

      it "asks in the checkout, as a dry run, in JSON" do
        answer
        expect(runner)
          .to have_received(:capture)
          .with("aethorify", "init", "--dry-run", "--json", chdir: path, timeout: described_class::TIMEOUT)
      end
    end

    context "when aethorify leaves files alone" do
      let(:hold) do
        { adapter: "api_docs/rswag_scalar", paths: %w[app/docs.rb app/docs.erb], changed: %w[app/docs.rb] }
      end

      before do
        document[:holds] = [hold]
        allow(runner).to receive(:capture).and_return(captured)
      end

      it "returns them" do
        expect(answer.holds).to eq([described_class::Hold.new(**hold)])
      end
    end

    context "when aethorify does not report them" do
      before do
        allow(runner).to receive(:capture).and_return(captured)
      end

      it "returns none" do
        expect(answer.holds).to be_empty
      end
    end

    context "when nothing is missing" do
      before do
        document[:adapters].each { |adapter| adapter[:status] = "present" }
        allow(runner).to receive(:capture).and_return(captured)
      end

      it "returns no adapters" do
        expect(answer.adapters).to be_empty
      end
    end

    context "when aethorify is not installed" do
      before do
        allow(runner).to receive(:capture).and_raise(Errno::ENOENT)
      end

      it "could not tell, with the reason absent" do
        expect(answer.unchecked).to have_attributes(reason: :absent)
      end

      it "reports no gap" do
        expect(answer.adapters).to be_empty
      end
    end

    context "when aethorify does not know --json" do
      before do
        allow(runner)
          .to receive(:capture)
          .and_return(failed("Unknown switches \"--json\"\n"))
      end

      it "could not tell, with the reason unsupported" do
        expect(answer.unchecked).to have_attributes(reason: :unsupported)
      end
    end

    context "when the document is of another version" do
      before do
        document[:version] = 2
        allow(runner).to receive(:capture).and_return(captured)
      end

      it "could not tell, with the reason unsupported" do
        expect(answer.unchecked).to have_attributes(reason: :unsupported)
      end
    end

    context "when the output is not JSON" do
      before do
        allow(runner).to receive(:capture).and_return(captured(stdout: "Dry-run complete"))
      end

      it "could not tell, with the reason unsupported" do
        expect(answer.unchecked).to have_attributes(reason: :unsupported)
      end
    end

    context "when aethorify fails" do
      before do
        allow(runner)
          .to receive(:capture)
          .and_return(failed("\nmise ERROR config not trusted\nmore\n"))
      end

      it "could not tell, with the first line it wrote" do
        expect(answer.unchecked).to have_attributes(reason: :failed, detail: "mise ERROR config not trusted")
      end

      it "reports no gap" do
        expect(answer.adapters).to be_empty
      end
    end

    context "when aethorify runs out of time" do
      before do
        allow(runner)
          .to receive(:capture)
          .and_return(failed("timed out"))
      end

      it "could not tell, with the reason timeout" do
        expect(answer.unchecked).to have_attributes(reason: :timeout)
      end
    end
  end
end
