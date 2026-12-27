# frozen_string_literal: true

require "aethor/pipeline/doctor/checks/local_configuration"

RSpec.describe Aethor::Pipeline::Doctor::Checks::LocalConfiguration do
  include_context "with a seeded pack"

  let(:finding) { Aethor::Pipeline::ProductRoot.with_explicit(root) { described_class.call } }

  context "without a host.yml", :without_host_file do
    it "is an error naming what the files leave out" do
      expect(finding).to have_attributes(
        status: Aethor::Pipeline::Doctor::Schema::STATUS_ERROR,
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

    it "is an error naming the release that moves it" do
      expect(finding).to have_attributes(
        status: Aethor::Pipeline::Doctor::Schema::STATUS_ERROR,
        message: /local\.yml is no longer read: install aethor 0\.10\.2/,
      )
    end
  end
end
