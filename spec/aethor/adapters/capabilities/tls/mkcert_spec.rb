# frozen_string_literal: true

require "pathname"

RSpec.describe Aethor::Adapters::Capabilities::Tls::Mkcert do
  let(:runner) { Aethor::Support::ProcessRunner }

  it_behaves_like "a capability adapter", :tls

  it { expect(described_class.tls_id).to eq(:mkcert) }

  it "checks its command" do
    allow(Aethor::Support::CommandCheck)
      .to receive(:new)
      .with("mkcert")
      .and_return(instance_double(Aethor::Support::CommandCheck, passes?: true))
    expect(described_class).to be_available
  end

  it "asks its CA check" do
    allow(described_class::CaTrust).to receive(:trusted?).and_return(true)
    expect(described_class).to be_ca_trusted
  end

  it "installs its CA, printing the preamble first" do
    allow(runner).to receive(:call_interactive).and_return(true)
    described_class.install_ca(preamble: "hello")
    expect(runner).to have_received(:call_interactive).with("mkcert", "-install", preamble: "hello")
  end

  it "writes the certificate for the names" do
    allow(runner).to receive(:call).and_return(true)
    described_class.write_certificate(cert_file: Pathname("c.pem"), key_file: Pathname("k.pem"), names: %w[a b])
    expect(runner).to have_received(:call).with("mkcert", "-cert-file", "c.pem", "-key-file", "k.pem", "a", "b")
  end
end
