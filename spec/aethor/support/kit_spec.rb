# frozen_string_literal: true

require "aethor/support/kit"

RSpec.describe Aethor::Support::Kit do
  describe ".configure!" do
    before do
      described_class.configure!
    end

    it "gives the kit the version of aethor" do
      expect(AethorKit::SETTINGS.program_version).to eq(Aethor::VERSION)
    end

    it "words the version of the logo title from the locale" do
      expect(AethorKit::Text.lookup("logo.edition", version: "1.2.3")).to eq("1.2.3")
    end

    it "words the usage line of the help from the locale" do
      expect(AethorKit::Text.lookup("help.usage", usage: "aethor up")).to eq("Usage:  aethor up")
    end

    it "picks the plural of the hidden lines from the locale" do
      expect(AethorKit::Text.lookup("failure_output.hidden", count: 3)).to start_with("... 3 lines hidden")
    end
  end

  describe ".translate" do
    it "answers nil for a key the locale does not have" do
      expect(described_class.translate("no.such.key")).to be_nil
    end
  end
end
