# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Doctor::Checks::UnsupportedConfigurations do
  include_context "with a seeded pack"

  let(:finding) { Aethor::Pipeline::ProductRoot.with_explicit(root) { described_class.call } }

  it "is ok for the seeded pack" do
    expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
  end

  it "reports an error for an unsupported configuration" do
    write_configuration("other/review.yml")
    expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_ERROR)
  end

  context "with two unsupported configurations" do
    let(:messages) do
      [
        "configuration review is not supported by this installation",
        "configuration staging is not supported by this installation",
      ]
    end

    before do
      write_configuration("other/review.yml")
      write_configuration("staging.yml")
    end

    it "joins one neutral message per configuration" do
      expect(finding.message.split("; ")).to eq(messages)
    end
  end

  it "does not report the files a registered kind owns" do
    register_fake_kind.call
    write_configuration("extra/one.yml")
    expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
  end

  it "has the unsupported_configurations id" do
    expect(described_class.id).to eq(:unsupported_configurations)
  end
end
