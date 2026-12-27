# frozen_string_literal: true

require_relative "../support/vendor_boundary"

RSpec.describe VendorBoundary do
  subject(:boundary) { described_class.new(REPO_ROOT) }

  it "names the tools of the modules and of the host" do
    expect(boundary.vendors).to include("traefik", "mkcert", "consul", "prometheus", "mise", "podman", "docker")
  end

  it "keeps vendor names out of lib/ and config/locales/, except in adapters" do
    expect(boundary.found).to eq({})
  end

  context "when a checkout breaks the boundary" do
    subject(:boundary) { described_class.new(root) }

    let(:root) { Dir.mktmpdir("vendor-boundary") }

    def write(path, text)
      target = File.join(root, path)
      FileUtils.mkdir_p(File.dirname(target))
      File.write(target, text)
    end

    before do
      FileUtils.mkdir_p(File.join(root, "modules/traefik"))
      write("lib/aethor/adapters/capabilities/ingress/traefik.rb", "# Traefik\n")
      write("lib/aethor/platform/wiring.rb", "# talks to Traefik\n")
      write("config/locales/platform/wiring/en.yml", "en:\n  note: install MKCERT\n")
    end

    after do
      FileUtils.remove_entry(root)
    end

    it "ignores adapters" do
      expect(boundary.found.keys).not_to include("lib/aethor/adapters/capabilities/ingress/traefik.rb")
    end

    it "reports a vendor named in code, whatever its case" do
      expect(boundary.found).to include("lib/aethor/platform/wiring.rb" => ["traefik"])
    end
  end
end
