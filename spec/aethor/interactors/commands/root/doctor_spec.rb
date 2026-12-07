# frozen_string_literal: true

require "aethor/interactors/commands/root/doctor"

RSpec.describe Aethor::Interactors::Commands::Root::Doctor do
  def fix = Aethor::Interactors::Steps::Doctor::Fix

  def report = Aethor::Interactors::Steps::Doctor::Report

  before do
    [fix, report].each { |step| allow(step).to receive(:call!) }
  end

  context "without --fix" do
    before do
      described_class.call(fix: false)
    end

    it "reports the health" do
      expect(report).to have_received(:call!)
    end

    it "does not offer repairs" do
      expect(fix).not_to have_received(:call!)
    end
  end

  context "with --fix" do
    before do
      described_class.call(fix: true)
    end

    it "reports and offers the repairs" do
      expect(fix).to have_received(:call!)
    end

    it "does not report a second time on its own" do
      expect(report).not_to have_received(:call!)
    end
  end
end
