# frozen_string_literal: true

require "tmpdir"
require "yaml"

RSpec.describe Aethor::Pipeline::Networking::TlsProvisioner do
  let(:tmp) { Pathname(Dir.mktmpdir("tls-provisioner")) }
  let(:implementation) { :mkcert }
  let(:tls) { Aethor::Adapters::Capabilities::Tls::Mkcert }

  let(:policy) do
    networking::TlsPolicy.new(
      implementation:,
      domain: "aethor.test",
      cert_file: tmp.join("certs", "tls.pem"),
      key_file: tmp.join("certs", "tls-key.pem"),
      dynamic_tls_file: tmp.join("certs", "dynamic", "tls.yml"),
      ingress: "traefik",
    )
  end

  def networking = Aethor::Pipeline::Networking

  def runner = Aethor::Support::ProcessRunner

  def mkcert_certificate_args
    ["-cert-file", policy.cert_file.to_s, "-key-file", policy.key_file.to_s, "*.aethor.test", "aethor.test"]
  end

  def expected_dynamic_tls
    { "tls" => { "certificates" => [{ "certFile" => "/certs/tls.pem", "keyFile" => "/certs/tls-key.pem" }] } }
  end

  def seed_certificates
    cert_file = policy.cert_file
    cert_file.dirname.mkpath
    cert_file.write("-----BEGIN CERTIFICATE-----")
    policy.key_file.write("-----BEGIN PRIVATE KEY-----")
  end

  def write_material(stamp)
    seed_certificates
    policy.names_file.write(stamp)
    described_class.provision(policy)
  end

  after do
    FileUtils.remove_entry(tmp)
  end

  describe ".provision" do
    before do
      allow(tls).to receive_messages(available?: true, ca_trusted?: false)
      allow(runner).to receive_messages(call: true, call_interactive: true)
    end

    describe "default provisioning" do
      let!(:provisioned) { described_class.provision(policy) }

      it { expect(provisioned).to be(true) }

      it "writes certificates with mkcert" do
        expect(runner).to have_received(:call).with("mkcert", *mkcert_certificate_args)
      end

      it "does not install the CA" do
        expect(runner).not_to have_received(:call_interactive)
      end

      it "writes the names stamp" do
        expect(policy.names_file.read).to eq("*.aethor.test\naethor.test\n")
      end

      it "writes the dynamic TLS config" do
        expect(YAML.safe_load_file(policy.dynamic_tls_file)).to eq(expected_dynamic_tls)
      end
    end

    it "installs the CA in TRUST mode when it is not trusted" do
      described_class.provision(policy, tls: networking::TlsMode::TRUST)
      expect(runner).to have_received(:call_interactive).with("mkcert", "-install", preamble: kind_of(String))
    end

    it "does not run mkcert -install when the CA is already trusted" do
      allow(tls).to receive(:ca_trusted?).and_return(true)
      described_class.provision(policy, tls: networking::TlsMode::TRUST)
      expect(runner).not_to have_received(:call_interactive)
    end

    it "raises when mkcert -install fails" do
      allow(runner).to receive(:call_interactive).and_return(false)
      expect { described_class.provision(policy, tls: networking::TlsMode::TRUST) }
        .to raise_error(networking::NetworkingError, /mkcert -install failed/)
    end

    it "raises when mkcert fails to write certificates" do
      allow(runner).to receive(:call).and_return(false)
      expect { described_class.provision(policy) }
        .to raise_error(networking::NetworkingError, /mkcert failed to write certificate material/)
    end

    it "reuses current certificate material" do
      write_material("*.aethor.test\naethor.test\n")
      expect(runner).not_to have_received(:call)
    end

    it "regenerates material when the names stamp is stale" do
      write_material("*.old.test\nold.test\n")
      expect(runner).to have_received(:call)
    end
  end

  describe "validation" do
    it "raises for an unsupported implementation" do
      other = policy.with(implementation: :other)
      allow(tls).to receive(:available?).and_return(true)
      expect { described_class.provision(other) }
        .to raise_error(networking::NetworkingError, /unsupported TLS implementation other/)
    end

    it "raises when mkcert is not available" do
      allow(tls).to receive(:available?).and_return(false)
      expect { described_class.provision(policy) }
        .to raise_error(networking::NetworkingError, /mkcert is not available/)
    end
  end

  describe ".install_ca" do
    before do
      allow(runner).to receive(:call_interactive).and_return(true)
    end

    it "raises when mkcert is missing" do
      allow(tls).to receive(:available?).and_return(false)
      expect { described_class.install_ca }.to raise_error(networking::NetworkingError, /not available/)
    end

    it "returns :already_trusted without running mkcert" do
      allow(tls).to receive_messages(available?: true, ca_trusted?: true)
      expect(described_class.install_ca).to eq(:already_trusted)
    end

    it "does not run mkcert when the CA is already trusted" do
      allow(tls).to receive_messages(available?: true, ca_trusted?: true)
      described_class.install_ca
      expect(runner).not_to have_received(:call_interactive)
    end

    it "returns :installed after running mkcert -install" do
      allow(tls).to receive_messages(available?: true, ca_trusted?: false)
      expect(described_class.install_ca).to eq(:installed)
    end

    it "runs mkcert -install when the CA is not trusted" do
      allow(tls).to receive_messages(available?: true, ca_trusted?: false)
      described_class.install_ca
      expect(runner).to have_received(:call_interactive).with("mkcert", "-install", preamble: kind_of(String))
    end
  end

  describe ".tool_available?" do
    it "asks the default TLS adapter" do
      allow(tls).to receive(:available?).and_return(true)
      expect(described_class.tool_available?).to be(true)
    end
  end

  describe ".ca_trusted?" do
    it "asks the default TLS adapter" do
      allow(tls).to receive(:ca_trusted?).and_return(true)
      expect(described_class.ca_trusted?).to be(true)
    end
  end

  describe ".adapter" do
    it { expect(described_class.adapter).to eq(tls) }
    it { expect(described_class.adapter(:mkcert)).to eq(tls) }
    it { expect(described_class.adapter(:other)).to be_nil }
  end

  describe ".adapter_of" do
    let(:graph) { instance_double(Aethor::Pipeline::Graph::Graph) }

    it "is nil for a graph with no TLS" do
      allow(graph).to receive(:node).and_return(nil)
      expect(described_class.adapter_of(graph)).to be_nil
    end
  end

  describe ".tool_name" do
    it { expect(described_class.tool_name).to eq("mkcert") }
  end
end
