# frozen_string_literal: true

require "aethor/extensions/static_site"

RSpec.describe Aethor::Extensions::StaticSite do
  subject(:site) { described_class.new(name: "docs", subdomain: "docs", directory: "/srv/docs") }

  let(:api_site) do
    described_class.new(name: "docs", subdomain: "docs", directory: "/srv", display_name: "Docs", description: "API")
  end

  it "keeps the name" do
    expect(site.name).to eq("docs")
  end

  it "keeps the subdomain" do
    expect(site.subdomain).to eq("docs")
  end

  it "keeps the directory" do
    expect(site.directory).to eq("/srv/docs")
  end

  it "has no display name or description unless given" do
    expect(site).to have_attributes(display_name: nil, description: nil)
  end

  it "keeps the display name and description" do
    expect(api_site).to have_attributes(display_name: "Docs", description: "API")
  end

  ["Docs", "9docs", "api_docs", "", "a.b"].each do |name|
    it "refuses the name #{name.inspect}" do
      expect { described_class.new(name:, subdomain: "docs", directory: "/srv") }
        .to raise_error(Aethor::Extensions::Error, /static site name/)
    end
  end

  it "refuses a subdomain that is not a label" do
    expect { described_class.new(name: "docs", subdomain: "a.b", directory: "/srv") }
      .to raise_error(Aethor::Extensions::Error, /static site subdomain/)
  end

  it "refuses a relative directory" do
    expect { described_class.new(name: "docs", subdomain: "docs", directory: "site") }
      .to raise_error(Aethor::Extensions::Error, /must be an absolute path/)
  end

  it "is on unless the extension says otherwise, as a site of an older extension is" do
    expect(site).to have_attributes(enabled: true, hints: {})
  end

  describe "#state" do
    let(:directory) { Dir.mktmpdir("site-") }

    after do
      FileUtils.remove_entry(directory)
    end

    it "is served when the site is on and its directory exists" do
      expect(described_class.new(name: "docs", subdomain: "docs", directory:).state).to eq(:served)
    end

    it "is not built when the site is on and its directory does not exist" do
      expect(site.state).to eq(:not_built)
    end

    it "is off when the extension says so, even with the directory there" do
      expect(described_class.new(name: "docs", subdomain: "docs", directory:, enabled: false).state).to eq(:off)
    end
  end

  describe "#hint" do
    let(:hints) { { off: "turn it on", not_built: "build it" } }

    it "is the hint of the current state" do
      expect(described_class.new(name: "docs", subdomain: "docs", directory: "/no/such/dir", hints:).hint)
        .to eq("build it")
    end

    it "is the hint of an off site" do
      expect(described_class.new(name: "docs", subdomain: "docs", directory: "/srv", enabled: false, hints:).hint)
        .to eq("turn it on")
    end

    it "is nil when the extension gave none" do
      expect(site.hint).to be_nil
    end

    it "accepts the keys as strings" do
      expect(described_class.new(name: "docs", subdomain: "docs", directory: "/srv", hints: { "off" => "x" }).hints)
        .to eq(off: "x")
    end
  end

  {
    { served: "x" } => /must be one of off, not_built/,
    { off: "" } => /must be a non-empty text/,
    { off: 1 } => /must be a non-empty text/,
  }.each do |hints, message|
    it "refuses the hints #{hints.inspect}" do
      expect { described_class.new(name: "docs", subdomain: "docs", directory: "/srv", hints:) }
        .to raise_error(Aethor::Extensions::Error, message)
    end
  end

  it "refuses a detail it does not know" do
    expect { described_class.new(name: "docs", subdomain: "docs", directory: "/srv", colour: "red") }
      .to raise_error(Aethor::Extensions::Error, /does not know colour/)
  end

  it "refuses hints that are not a mapping" do
    expect { described_class.new(name: "docs", subdomain: "docs", directory: "/srv", hints: ["x"]) }
      .to raise_error(Aethor::Extensions::Error, /must be a mapping/)
  end
end
