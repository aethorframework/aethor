# frozen_string_literal: true

RSpec.describe Aethor::Workspace::BootstrappedMarker do
  include_context "with an isolated state home"

  it "keeps the marker in the state directory" do
    expect(described_class.path).to eq(File.join(state_home, "aethor", "bootstrapped"))
  end

  it "is marked after mark!" do
    described_class.mark!
    expect(described_class).to be_marked
  end
end
