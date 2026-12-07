# frozen_string_literal: true

require "aethor/interactors/steps/reconcile/inspect"

RSpec.describe Aethor::Interactors::Steps::Reconcile::Inspect do
  describe Aethor::Interactors::Steps::Reconcile::Inspect::TargetLine do
    let(:local) { Aethor::Pipeline::Reconcile::LocalTarget.new(profile: "default") }
    let(:other) { FakeConfigurationKind::Target.new(configuration: "review", instance: "one") }

    it "names a local target without an instance" do
      expect(described_class.key(local)).to eq(:target)
    end

    it "names a target that has an instance with it" do
      expect(described_class.key(other)).to eq(:target_with_instance)
    end

    it "gives the configuration and the profile of the target" do
      expect(described_class.fields(local)).to include(configuration: "local", profile: "default")
    end
  end
end
