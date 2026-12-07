# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Modules::Bindings::Registry do
  subject(:registry) { described_class.new }

  let(:reset) { CommunitySpecHelpers::ExtensionsReset.new }

  let(:adapter) do
    Class.new(Aethor::Pipeline::Modules::Bindings::ProviderAdapter) do
      class << self
        def provider_id = :sample
      end
    end
  end

  around do |example|
    reset.call { example.run }
  end

  it "fetches a registered provider" do
    registry.register_provider(adapter)
    expect(registry.fetch_provider("sample")).to be(adapter)
  end

  it "fetches a provider registered by an extension" do
    klass = adapter
    Aethor::Extensions.register("fake") { |extension| extension.adapters(:provider, klass) }
    expect(registry.fetch_provider(:sample)).to be(adapter)
  end

  it "refuses an unknown provider" do
    expect { registry.fetch_provider("nothing") }
      .to raise_error(Aethor::Pipeline::Modules::Bindings::AdapterError, /unknown provider adapter nothing/)
  end
end
