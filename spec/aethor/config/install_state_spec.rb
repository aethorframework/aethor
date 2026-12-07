# frozen_string_literal: true

RSpec.describe Aethor::Config::InstallState do
  include_context "with an isolated state home"

  it "keeps the state directory under XDG_STATE_HOME" do
    expect(described_class.state_dir).to eq(File.join(state_home, "aethor"))
  end

  it "keeps the package manager file in the state directory" do
    expect(described_class.package_manager_path).to eq(File.join(state_home, "aethor", "package_manager"))
  end

  it "writes the package manager into the state directory" do
    described_class.write_package_manager!("apt")
    expect(File.read(File.join(state_home, "aethor", "package_manager"))).to eq("apt\n")
  end

  it "keeps the installation binding in the same state directory" do
    expect(Aethor::Workspace::Binding::InstallationState.state_path)
      .to eq(File.join(described_class.state_dir, "community-installation.yml"))
  end
end
