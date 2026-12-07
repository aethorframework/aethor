# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Rendering::RenderRequest do
  let(:tls_mode) { Aethor::Pipeline::Networking::TlsMode }

  describe ".build" do
    it "defaults to no output and PROVISION TLS" do
      request = described_class.build(module_binding: :binding)
      expect(request).to have_attributes(module_binding: :binding, output: nil, tls: tls_mode::PROVISION)
    end

    it "coerces a symbol TLS mode" do
      expect(described_class.build(module_binding: :binding, output: "out.yml", tls: :trust))
        .to have_attributes(output: "out.yml", tls: tls_mode::TRUST)
    end

    it "keeps a TlsMode instance" do
      expect(described_class.build(module_binding: :binding, tls: tls_mode::SKIP).tls).to be(tls_mode::SKIP)
    end

    it "rejects an unknown TLS mode" do
      expect { described_class.build(module_binding: :binding, tls: :nope) }.to raise_error(ArgumentError)
    end
  end
end
