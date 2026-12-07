# frozen_string_literal: true

RSpec.describe Aethor::Support::GemServer do
  subject(:server) { described_class.new(fetcher:) }

  let(:spec_struct) { Struct.new(:version) }
  let(:found) { [] }
  let(:errors) { [] }
  let(:fetcher) { instance_double(Gem::SpecFetcher, spec_for_dependency: [found, errors]) }

  def release(text) = [spec_struct.new(Gem::Version.new(text)), :source]

  context "with stable and prerelease versions" do
    let(:found) { [release("0.1.0"), release("0.3.0.rc1"), release("0.2.0")] }

    it "returns the newest stable version" do
      expect(server.latest("aethor")).to eq(Gem::Version.new("0.2.0"))
    end
  end

  context "when the gem is unknown" do
    it "returns nil" do
      expect(server.latest("unknown")).to be_nil
    end
  end

  context "when the server reports a fetch problem" do
    let(:errors) { ["no connection"] }

    it "raises Unavailable" do
      expect { server.latest("aethor") }.to raise_error(described_class::Unavailable)
    end
  end

  context "when the connection fails" do
    before do
      allow(fetcher).to receive(:spec_for_dependency).and_raise(SocketError, "offline")
    end

    it "raises Unavailable" do
      expect { server.latest("aethor") }.to raise_error(described_class::Unavailable, "offline")
    end
  end
end
