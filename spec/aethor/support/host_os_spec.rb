# frozen_string_literal: true

require "aethor/support/host_os"

RSpec.describe Aethor::Support::HostOs do
  include TmpRoot

  describe ".os_key" do
    it "names macOS" do
      expect(described_class.os_key(host_os: "darwin24")).to eq(:macos)
    end

    it "names Linux" do
      expect(described_class.os_key(host_os: "linux-gnu")).to eq(:linux)
    end

    it "knows no other" do
      expect(described_class.os_key(host_os: "mingw32")).to eq(:unknown)
    end
  end

  describe ".release_ids" do
    let(:path) { File.join(root, "os-release") }

    it "lists the distribution and those it is like" do
      File.write(path, %(NAME="Linux Mint"\nID=linuxmint\nID_LIKE="ubuntu debian"\n))
      expect(described_class.release_ids(path:)).to eq(%w[linuxmint ubuntu debian])
    end

    it "skips comments" do
      File.write(path, "# ID=debian\nID=arch\n")
      expect(described_class.release_ids(path:)).to eq(%w[arch])
    end

    it "is empty without the file" do
      expect(described_class.release_ids(path:)).to eq([])
    end
  end
end
