# frozen_string_literal: true

RSpec.describe Aethor::Support::Locale::Active do
  include_context "with an isolated state home"

  it "keeps the locale file in the state directory" do
    expect(described_class.path).to eq(File.join(state_home, "aethor", "locale"))
  end

  it "writes the selected locale there" do
    described_class.switch!("en")
    expect(File.read(File.join(state_home, "aethor", "locale"))).to eq("en\n")
  end
end
