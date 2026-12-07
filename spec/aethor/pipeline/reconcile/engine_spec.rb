# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Reconcile::Engine do
  let(:reset) { CommunitySpecHelpers::ExtensionsReset.new }
  let(:target) { FakeConfigurationKind::Target.new(configuration: "review", instance: "one") }

  around do |example|
    reset.call { example.run }
  end

  it "takes the resources of a non-local target from the inventory of its kind" do
    Aethor::Extensions
      .register("fake") { |extension| extension.configuration_kind(**FakeConfigurationKind.attributes) }
    expect(described_class.resources_for("/product", target:)).to eq([:inventory, "/product", "review"])
  end

  it "refuses a non-local target whose kind is not installed" do
    expect { described_class.resources_for("/product", target:) }
      .to raise_error(Aethor::Pipeline::Reconcile::ValidationError, /not supported by this installation/)
  end
end
