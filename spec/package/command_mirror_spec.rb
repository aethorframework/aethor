# frozen_string_literal: true

require_relative "../support/command_mirror"

RSpec.describe CommandMirror do
  subject(:mirror) { described_class.new(REPO_ROOT) }

  described_class.new(REPO_ROOT).verbs.each do |verb|
    it "mirrors #{verb}" do
      expect(mirror.missing(verb)).to be_empty
    end
  end

  it "keeps one interactor per verb under interactors/commands/, and no other file" do
    expect(mirror.interactors).to eq(mirror.verbs - described_class::WITHOUT_INTERACTOR)
  end

  it "reports what an unmirrored verb lacks" do
    expect(mirror.missing("local/absent")).to include("lib/aethor/interactors/commands/local/absent.rb")
  end
end
