# frozen_string_literal: true

require "webmock"
require "webmock/rspec/matchers"
require "aethor/adapters/runtime/docker_hub"
require "aethor/pipeline/runtime/manifest_probe"

RSpec.describe Aethor::Pipeline::Runtime::ManifestProbe do
  include WebMock::API
  include WebMock::Matchers

  subject(:probe) { described_class }

  let(:manifest) { "https://registry-1.docker.io/v2/library/redis/manifests/8.8" }
  let(:token_url) { "https://auth.docker.io/token?service=registry.docker.io&scope=repository:library/redis:pull" }

  let(:challenge) do
    'Bearer realm="https://auth.docker.io/token",service="registry.docker.io",scope="repository:library/redis:pull"'
  end

  def hub = Aethor::Adapters::Runtime::DockerHub::REGISTRY

  around do |example|
    WebMock.enable!
    WebMock.disable_net_connect!
    example.run
  ensure
    WebMock.reset!
    WebMock.allow_net_connect!
    WebMock.disable!
  end

  it "is remote when the registry has the manifest" do
    stub_request(:head, manifest).to_return(status: 200)
    expect(probe.call("redis:8.8", registry: hub).status).to eq(:remote)
  end

  it "asks for every manifest kind so multi-platform images match" do
    stub_request(:head, manifest).with(headers: { "Accept" => /oci\.image\.index/ }).to_return(status: 200)
    expect(probe.call("redis:8.8", registry: hub).status).to eq(:remote)
  end

  context "when the registry answers with a Bearer challenge" do
    let(:challenged) { { status: 401, headers: { "WWW-Authenticate" => challenge } } }

    before do
      stub_request(:get, token_url).to_return(body: { token: "abc" }.to_json)
    end

    it "retries with the anonymous token from the challenge's realm" do
      stub_request(:head, manifest).to_return(challenged, { status: 404 })
      expect(probe.call("redis:8.8", registry: hub)).to have_attributes(status: :missing, reason: "HTTP 404")
    end

    it "sends the token as a Bearer credential" do
      stub_request(:head, manifest).to_return(challenged, { status: 200 })
      probe.call("redis:8.8", registry: hub)
      expect(a_request(:head, manifest).with { |request| request.headers.value?("Bearer abc") }).to have_been_made
    end

    it "needs credentials when the token is not enough" do
      stub_request(:head, manifest).to_return(challenged, { status: 401 })
      expect(probe.call("redis:8.8", registry: hub).status).to eq(:credentials_required)
    end
  end

  it "is unknown with the host and error when the registry cannot be reached" do
    stub_request(:head, manifest).to_raise(SocketError.new("no such host"))
    expect(probe.call("redis:8.8", registry: hub))
      .to have_attributes(status: :unknown, reason: "registry-1.docker.io: no such host")
  end

  it "is unknown on an unexpected answer" do
    stub_request(:head, manifest).to_return(status: 500)
    expect(probe.call("redis:8.8", registry: hub)).to have_attributes(status: :unknown, reason: "HTTP 500")
  end

  it "asks no registry for an unqualified name without one" do
    expect(probe.call("redis:8.8").status).to eq(:unknown)
  end
end
