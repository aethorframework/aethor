# frozen_string_literal: true

require "aethor/support/verbosity"

RSpec.describe Aethor::Support::Verbosity do
  after do
    described_class.enabled = false
  end

  describe ".requested_in?" do
    it "is false for nil" do
      expect(described_class.requested_in?(nil)).to be(false)
    end

    it "reads a symbol key" do
      expect(described_class.requested_in?(verbose: true)).to be(true)
    end

    it "reads a string key" do
      expect(described_class.requested_in?("verbose" => true)).to be(true)
    end

    it "is false when verbose is absent or falsey" do
      expect([{}, { verbose: false }, { "verbose" => nil }].map { |hash| described_class.requested_in?(hash) })
        .to eq([false, false, false])
    end
  end

  describe ".with" do
    context "when enabling verbosity inside the block" do
      let(:inside) { described_class.with(true) { described_class.enabled? } }

      before do
        described_class.enabled = false
        inside
      end

      it "is enabled inside the block" do
        expect(inside).to be(true)
      end

      it "restores the previous value" do
        expect(described_class.enabled?).to be(false)
      end
    end

    context "when the block raises" do
      before do
        described_class.enabled = true
        begin
          described_class.with(false) { raise "boom" }
        rescue RuntimeError
          nil
        end
      end

      it "restores the previous value" do
        expect(described_class.enabled?).to be(true)
      end

      it "propagates the error" do
        expect { described_class.with(false) { raise "boom" } }.to raise_error("boom")
      end
    end
  end
end
