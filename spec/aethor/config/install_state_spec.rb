# frozen_string_literal: true

RSpec.describe Aethor::Config::InstallState do
  include_context "with an isolated state home"

  let(:legacy) { File.join(state_home, "aethor", "package_manager") }

  def write_legacy(name)
    FileUtils.mkdir_p(File.dirname(legacy))
    File.write(legacy, "#{name}\n")
  end

  it "keeps the state directory under XDG_STATE_HOME" do
    expect(described_class.state_dir).to eq(File.join(state_home, "aethor"))
  end

  it "keeps the earlier releases' package manager file in the state directory" do
    expect(described_class.package_manager_path).to eq(legacy)
  end

  it "keeps the installation binding in the same state directory" do
    expect(Aethor::Workspace::Binding::InstallationState.state_path)
      .to eq(File.join(described_class.state_dir, "community-installation.yml"))
  end

  describe ".write_package_manager!" do
    it "writes the package manager in the host's file" do
      described_class.write_package_manager!("apt")
      expect(Aethor::Config::HostFile.default.value("package_manager")).to eq("apt")
    end
  end

  describe ".package_manager" do
    it "reads the host's file first" do
      write_legacy("pacman")
      described_class.write_package_manager!("apt")
      expect(described_class.package_manager).to eq("apt")
    end

    it "reads the state file of earlier releases when the host's file does not say" do
      write_legacy("pacman")
      expect(described_class.package_manager).to eq("pacman")
    end

    it "falls back to the default adapter" do
      expect(described_class.package_manager).to eq(described_class::DEFAULT_PACKAGE_MANAGER)
    end
  end

  describe ".package_manager_configured?" do
    it "is false before the host chose one" do
      expect(described_class).not_to be_package_manager_configured
    end

    it "is true once the host's file says" do
      described_class.write_package_manager!("apt")
      expect(described_class).to be_package_manager_configured
    end

    it "is true with the state file of earlier releases" do
      write_legacy("apt")
      expect(described_class).to be_package_manager_configured
    end
  end

  describe ".legacy_package_manager" do
    it "is nil without the state file" do
      expect(described_class.legacy_package_manager).to be_nil
    end
  end
end
