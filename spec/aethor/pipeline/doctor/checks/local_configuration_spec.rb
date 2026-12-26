# frozen_string_literal: true

require "aethor/pipeline/doctor/checks/local_configuration"

RSpec.describe Aethor::Pipeline::Doctor::Checks::LocalConfiguration do
  include_context "with a seeded pack"

  let(:finding) { Aethor::Pipeline::ProductRoot.with_explicit(root) { described_class.call } }

  it "is ok for a pack without local.yml" do
    expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
  end

  context "with the local.yml of an earlier release" do
    before do
      make_legacy_pack
    end

    it "warns that it is read for the last time" do
      expect(finding)
        .to have_attributes(status: Aethor::Pipeline::Doctor::Schema::STATUS_WARNING, message: /local\.yml/)
    end

    it "names the migration and where each part goes" do
      expect(finding.resolution).to include("aethor migrate", "host.yml", "profiles/<name>.yml")
    end
  end
end
