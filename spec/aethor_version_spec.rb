# frozen_string_literal: true

RSpec.describe Aethor do
  context "with the Community CLI version" do
    it "prints the Community package version for --version" do
      expect { described_class.start(["--version"]) }.to output("#{Aethor::VERSION}\n").to_stdout
    end
  end
end
