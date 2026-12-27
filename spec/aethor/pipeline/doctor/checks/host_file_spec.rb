# frozen_string_literal: true

require "aethor/pipeline/doctor/checks/host_file"

RSpec.describe Aethor::Pipeline::Doctor::Checks::HostFile do
  let(:schema) { Aethor::Pipeline::Doctor::Schema }
  let(:host_file) { Aethor::Config::HostFile.default }

  def write(text)
    path = host_file.path
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
  end

  describe ".call" do
    it "warns while the machine has no host file", :without_host_file do
      expect(described_class.call)
        .to have_attributes(status: schema::STATUS_WARNING, resolution: /aethor init writes it \(host.yml/)
    end

    it "is ok with choices aethor has" do
      host_file.write!("package_manager", "homebrew")
      host_file.write!("locale", "en")
      expect(described_class.call.status).to eq(schema::STATUS_OK)
    end

    it "is an error with a choice no adapter serves" do
      host_file.write!("package_manager", "chocolatey")
      expect(described_class.call)
        .to have_attributes(status: schema::STATUS_ERROR, message: /package_manager: chocolatey/)
    end

    it "is an error with a locale aethor does not ship" do
      host_file.write!("locale", "xx")
      expect(described_class.call.message).to include("locale: xx")
    end

    it "warns about a key aethor does not read" do
      host_file.write!("tools", ["jq"])
      expect(described_class.call).to have_attributes(status: schema::STATUS_WARNING, message: /tools/)
    end

    it "is an error with a file it cannot read" do
      write("kind: Workspace\n")
      expect(described_class.call).to have_attributes(status: schema::STATUS_ERROR, message: /not of kind Host/)
    end
  end

  describe ".unserved" do
    it "reads the adapter of a choice given as a mapping" do
      expect(described_class.unserved("ingress" => { "adapter" => "traefik", "version" => "3.7" })).to eq([])
    end

    it "checks no adapter for dns" do
      expect(described_class.unserved("dns" => "docker")).to eq([])
    end
  end
end
