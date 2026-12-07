# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Reconcile::StatePathLayout do
  let(:local) { Aethor::Pipeline::Reconcile::LocalTarget.build(profile: "dev") }
  let(:other) { FakeConfigurationKind::Target.new(configuration: "review", instance: "one") }

  it "lays out a local target as configuration, profile and the nil instance" do
    expect(described_class.segments_for(local)).to eq(%w[local dev _])
  end

  it "lays out another target with its profile segment and instance" do
    expect(described_class.segments_for(other)).to eq(%w[review _ one])
  end

  it "uses the profile segment as the checkpoint profile field" do
    expect(described_class.checkpoint_profile_field(local)).to eq("dev")
  end
end
