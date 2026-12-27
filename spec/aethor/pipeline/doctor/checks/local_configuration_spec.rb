# frozen_string_literal: true

require "aethor/pipeline/doctor/checks/local_configuration"

RSpec.describe Aethor::Pipeline::Doctor::Checks::LocalConfiguration do
  include_context "with a seeded pack"

  let(:finding) { Aethor::Pipeline::ProductRoot.with_explicit(root) { described_class.call } }

  context "with a host.yml that says nothing" do
    it "names what aethor takes from its defaults" do
      expect(finding).to have_attributes(
        status: Aethor::Pipeline::Doctor::Schema::STATUS_WARNING,
        message: a_string_including("host.yml runtime"),
      )
    end
  end

  context "when the pack and host.yml say everything" do
    before do
      Aethor::Pipeline::Pack::Migration.plan(root).write_defaults!
    end

    it "is ok" do
      expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
    end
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
