# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Networking::TlsMode do
  describe "constants" do
    it "SKIP neither provisions nor installs the CA" do
      expect(described_class::SKIP).to have_attributes(name: :skip, provision?: false, install_ca?: false)
    end

    it "PROVISION provisions without installing the CA" do
      expect(described_class::PROVISION).to have_attributes(name: :provision, provision?: true, install_ca?: false)
    end

    it "TRUST provisions and installs the CA" do
      expect(described_class::TRUST).to have_attributes(name: :trust, provision?: true, install_ca?: true)
    end
  end

  describe ".coerce" do
    it "returns a TlsMode unchanged" do
      expect(described_class.coerce(described_class::TRUST)).to be(described_class::TRUST)
    end

    it "maps symbols and strings to the constants" do
      expect([described_class.coerce(:skip), described_class.coerce("trust")])
        .to eq([described_class::SKIP, described_class::TRUST])
    end

    it "raises ArgumentError for an unknown mode" do
      expect { described_class.coerce(:bogus) }.to raise_error(ArgumentError, /unknown TLS mode :bogus/)
    end
  end
end
