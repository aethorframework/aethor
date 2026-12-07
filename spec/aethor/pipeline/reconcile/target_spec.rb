# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Reconcile::Target do
  let(:reset) { CommunitySpecHelpers::ExtensionsReset.new }
  let(:unsupported) { "configuration review is not supported by this installation" }

  around do |example|
    reset.call { example.run }
  end

  it "builds a local target for the local configuration" do
    expect(described_class.build(configuration: "local", profile: "dev"))
      .to be_a(Aethor::Pipeline::Reconcile::LocalTarget)
  end

  it "rejects an instance for the local configuration" do
    expect { described_class.build(configuration: "local", profile: "dev", instance: "x") }
      .to raise_error(Aethor::Pipeline::Reconcile::ValidationError, "local target rejects instance")
  end

  it "rejects a blank configuration" do
    expect { described_class.build(configuration: " ") }
      .to raise_error(Aethor::Pipeline::Reconcile::ValidationError, "configuration must be present")
  end

  it "refuses a non-local configuration without a kind" do
    expect { described_class.build(configuration: "review", instance: "one") }
      .to raise_error(Aethor::Pipeline::Reconcile::ValidationError, unsupported)
  end

  it "refuses a non-local configuration with an unregistered kind" do
    expect { described_class.build(configuration: "review", kind: :fake, instance: "one") }
      .to raise_error(Aethor::Pipeline::Reconcile::ValidationError, unsupported)
  end

  it "builds the target with the registered kind's target class" do
    Aethor::Extensions
      .register("fake") { |extension| extension.configuration_kind(**FakeConfigurationKind.attributes) }
    expect(described_class.build(configuration: "review", kind: :fake, instance: "one"))
      .to eq(FakeConfigurationKind::Target.new(configuration: "review", instance: "one"))
  end
end
