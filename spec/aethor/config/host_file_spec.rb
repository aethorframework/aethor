# frozen_string_literal: true

require "aethor/config/host_file"

RSpec.describe Aethor::Config::HostFile do
  include TmpRoot

  subject(:file) { described_class.new(path:) }

  let(:path) { File.join(root, "aethor", "host.yml") }

  describe ".default" do
    it "lives in aethor's configuration directory" do
      expect(described_class.default.path).to eq(File.join(ENV.fetch("XDG_CONFIG_HOME"), "aethor", "host.yml"))
    end
  end

  describe "#write!" do
    it "writes a host file with the choice" do
      file.write!("package_manager", "apt")
      expect(YAML.safe_load_file(path))
        .to eq("apiVersion" => "aethorframework.org/v1alpha1", "kind" => "Host", "package_manager" => "apt")
    end

    it "keeps the other choices" do
      file.write!("locale", "en")
      file.write!("package_manager", "apt")
      expect(file.read).to eq("locale" => "en", "package_manager" => "apt")
    end
  end

  describe "#delete!" do
    it "removes the choice" do
      file.write!("locale", "en")
      file.delete!("locale")
      expect(file.read).to eq({})
    end

    it "writes nothing without the file" do
      file.delete!("locale")
      expect(File).not_to exist(path)
    end
  end

  describe "#ensure!" do
    it "writes the file when it is missing, with the values given" do
      file.ensure!("package_manager" => "apt", "locale" => nil)
      expect(file.read).to eq("package_manager" => "apt")
    end

    it "leaves an existing file alone" do
      file.write!("locale", "en")
      file.ensure!("locale" => "es")
      expect(file.value("locale")).to eq("en")
    end
  end

  describe "#load" do
    it "is empty without the file" do
      expect(file.load).to eq({})
    end

    context "with a file of another kind" do
      before do
        FileUtils.mkdir_p(File.dirname(path))
        File.write(path, "kind: Workspace\n")
      end

      it "raises" do
        expect { file.load }.to raise_error(described_class::Invalid, /not of kind Host/)
      end

      it "reads as no choice" do
        expect(file.read).to eq({})
      end
    end

    context "with a file that is not YAML" do
      before do
        FileUtils.mkdir_p(File.dirname(path))
        File.write(path, "kind: [Host\n")
      end

      it "raises" do
        expect { file.load }.to raise_error(described_class::Invalid, /not YAML/)
      end
    end

    context "with a file that is not a mapping" do
      before do
        FileUtils.mkdir_p(File.dirname(path))
        File.write(path, "- Host\n")
      end

      it "raises" do
        expect { file.load }.to raise_error(described_class::Invalid, /not a mapping/)
      end
    end
  end
end
