# frozen_string_literal: true

require "tmpdir"

RSpec.describe Aethor::Extensions::Discovery do
  let(:spec_class) { Struct.new(:name, :version, :metadata) }
  let(:candidates) { described_class.new(specs).call }

  let(:specs) do
    [
      spec_class.new("zeta", Gem::Version.new("1.0"), { "aethor_extension" => "zeta/boot" }),
      spec_class.new("plain", Gem::Version.new("1.0"), {}),
      spec_class.new("alpha", Gem::Version.new("1.0"), { "aethor_extension" => "alpha/boot" }),
      spec_class.new("alpha", Gem::Version.new("2.0"), { "aethor_extension" => "alpha/boot2" }),
      spec_class.new("blank", Gem::Version.new("1.0"), { "aethor_extension" => "  " }),
    ]
  end

  it "lists declaring gems in gem-name order" do
    expect(candidates.map(&:name)).to eq(%w[alpha zeta])
  end

  it "uses the newest version of a gem" do
    expect(candidates.first.require_path).to eq("alpha/boot2")
  end

  it "ignores gems without the metadata" do
    expect(candidates.map(&:name)).not_to include("plain", "blank")
  end

  describe "Candidate#require_extension" do
    let(:broken_path) do
      File.join(Dir.mktmpdir("aethor-extension"), "broken.rb").tap { |path| File.write(path, "raise \"boom\"\n") }
    end

    after do
      FileUtils.remove_entry(File.dirname(broken_path))
    end

    it "wraps a missing require path in a neutral error" do
      candidate = described_class::Candidate.new(name: "ghost", require_path: "aethor_missing_extension_path")
      expect { candidate.require_extension }
        .to raise_error(Aethor::Extensions::Error, /extension ghost could not be loaded/)
    end

    it "wraps an error raised by the extension file" do
      candidate = described_class::Candidate.new(name: "broken", require_path: broken_path)
      expect { candidate.require_extension }
        .to raise_error(Aethor::Extensions::Error, /broken could not be loaded: boom/)
    end
  end
end
