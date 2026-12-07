# frozen_string_literal: true

require "aethor/interactors/commands/local/profile"

RSpec.describe Aethor::Interactors::Commands::Local::Profile do
  def list = Aethor::Interactors::Steps::Profile::List

  def switch = Aethor::Interactors::Steps::Profile::Switch

  before do
    [list, switch].each { |step| allow(step).to receive(:call!) }
  end

  context "without a name" do
    before do
      described_class.call(profile: "")
    end

    it "lists the profiles" do
      expect(list).to have_received(:call!)
    end

    it "does not switch" do
      expect(switch).not_to have_received(:call!)
    end
  end

  context "with a name" do
    before do
      described_class.call(profile: "minimal")
    end

    it "switches to that profile" do
      expect(switch).to have_received(:call!).with(having_attributes(profile: "minimal"))
    end

    it "does not list" do
      expect(list).not_to have_received(:call!)
    end
  end
end
