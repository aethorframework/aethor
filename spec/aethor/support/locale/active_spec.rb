# frozen_string_literal: true

RSpec.describe Aethor::Support::Locale::Active do
  include_context "with an isolated state home"

  let(:host_file) { Aethor::Config::HostFile.default }
  let(:legacy) { File.join(state_home, "aethor", "locale") }

  def write_legacy(name)
    FileUtils.mkdir_p(File.dirname(legacy))
    File.write(legacy, "#{name}\n")
  end

  describe ".switch!" do
    it "writes the locale in the host's file" do
      described_class.switch!("en")
      expect(host_file.value("locale")).to eq("en")
    end

    it "refuses a locale aethor does not ship" do
      expect { described_class.switch!("xx") }.to raise_error(Aethor::Support::Locale::ValidationError, /xx/)
    end
  end

  describe ".local_name" do
    it "reads the host's file first" do
      write_legacy("es")
      described_class.switch!("en")
      expect(described_class.local_name).to eq("en")
    end

    it "reads the state file of earlier releases when the host's file does not say" do
      write_legacy("en")
      expect(described_class.local_name).to eq("en")
    end

    it "is nil when neither says" do
      expect(described_class.local_name).to be_nil
    end
  end

  describe ".legacy_path" do
    it "keeps the earlier releases' file in the state directory" do
      expect(described_class.legacy_path).to eq(legacy)
    end
  end

  describe ".clear!" do
    it "forgets the choice in both files" do
      write_legacy("en")
      described_class.switch!("en")
      described_class.clear!
      expect(described_class.local_name).to be_nil
    end
  end
end
