# frozen_string_literal: true

require "tmpdir"

RSpec.describe Aethor::Adapters::Capabilities::Tls::Mkcert::CaTrust do
  let(:dir) { Pathname(Dir.mktmpdir("aethor-caroot-")) }
  let(:runner) { Aethor::Support::ProcessRunner }
  let(:installed) { true }

  before do
    allow(Aethor::Support::CommandCheck)
      .to receive(:new)
      .with("mkcert")
      .and_return(instance_double(Aethor::Support::CommandCheck, passes?: installed))
    allow(runner)
      .to receive(:capture)
      .with("mkcert", "-CAROOT")
      .and_return(runner::CaptureResult.new(success: true, stdout: "#{dir}\n", stderr: ""))
  end

  after do
    FileUtils.remove_entry(dir)
  end

  it "is untrusted with no root CA" do
    expect(described_class).not_to be_trusted
  end

  context "with a root CA" do
    before do
      dir.join("rootCA.pem").write("pem")
    end

    it { expect(described_class.root_ca_file).to eq(dir.join("rootCA.pem")) }

    it "asks the keychain on macOS" do
      allow(described_class).to receive(:host_os).and_return("darwin24")
      allow(runner)
        .to receive(:capture).with("security", "verify-cert", "-c", dir.join("rootCA.pem").to_s)
        .and_return(runner::CaptureResult.new(success: true, stdout: "", stderr: ""))
      expect(described_class).to be_trusted
    end

    it "looks for the installed certificate on Linux" do
      allow(described_class).to receive(:host_os).and_return("linux-gnu")
      allow(Dir).to receive(:glob).and_return(["/etc/ssl/certs/mkcert.pem"])
      expect(described_class).to be_trusted
    end
  end

  context "without the tool" do
    let(:installed) { false }

    it { expect(described_class.caroot_directory).to be_nil }
  end
end
