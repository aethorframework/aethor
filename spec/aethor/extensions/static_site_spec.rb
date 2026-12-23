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
end
