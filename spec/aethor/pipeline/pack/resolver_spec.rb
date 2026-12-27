# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Pack::Resolver do
  include_context "with a seeded pack"

  it "resolves the local configuration" do
    expect(described_class.resolve(root).configuration_name).to eq("local")
  end

  it "refuses an unsupported configuration with the neutral message" do
    write_configuration("other/review.yml")
    expect { described_class.resolve(root, configuration: "review") }.to raise_error(
      Aethor::Pipeline::Pack::ValidationError,
      "configuration review is not supported by this installation"
    )
  end

  it "reports a name that exists nowhere as unknown" do
    expect { described_class.resolve(root, configuration: "nothing") }
      .to raise_error(Aethor::Pipeline::Pack::ValidationError, "unknown configuration nothing")
  end

  it "delegates a kind's configuration to the kind's resolver" do
    register_fake_kind.call
    write_configuration("extra/one.yml")
    expect(described_class.resolve(root, configuration: "one")).to eq([:resolved, "one"])
  end

  it "gives the kind's resolver the product root" do
    register_fake_kind.call(resolver: ->(request) { request.product_root })
    write_configuration("extra/one.yml")
    expect(described_class.resolve(root, configuration: "one")).to eq(root)
  end
end
