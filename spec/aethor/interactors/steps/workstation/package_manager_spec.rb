# frozen_string_literal: true

require "aethor/interactors/steps/workstation/package_manager"

RSpec.describe Aethor::Interactors::Steps::Workstation::PackageManager do
  def result(ready)
    described_class.call(consent: instance_double(Aethor::Cli::Consent, package_manager_ready?: ready))
  end

  it "goes on once a package manager is chosen" do
    expect(result(true)).to be_success
  end

  it "halts when the user cancels the choice" do
    expect(result(false)).to have_attributes(halted: true)
  end
end
