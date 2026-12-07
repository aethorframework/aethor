# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Kind do
  subject(:kind) do
    described_class.new(
      id: :vcs,
      group: "host",
      contract: %i[command clone],
      extension_name: nil,
      id_method: nil,
      built_in: { "git" => %w[host/vcs/git Host::Vcs::Git] },
    )
  end

  it { expect(kind).not_to be_extensible }
  it { expect(kind.ids).to eq(["git"]) }
  it { expect(kind.find("git")).to eq(Aethor::Adapters::Host::Vcs::Git) }
  it { expect(kind.find("svn")).to be_nil }
  it { expect(kind.missing(%i[command])).to eq(%i[clone]) }
  it { expect(kind.extension_adapters).to eq([]) }

  context "with a kind extensions add to" do
    subject(:kind) do
      described_class.new(
        id: :providers,
        group: "capabilities",
        contract: %i[provider_id],
        extension_name: :provider,
        id_method: :provider_id,
        built_in: {},
      )
    end

    let(:provider) do
      Class.new do
        class << self
          def provider_id = :cloud
        end
      end
    end

    before do
      allow(Aethor::Extensions).to receive(:adapters).with(:provider).and_return([provider])
    end

    it { expect(kind).to be_extensible }
    it { expect(kind.ids).to eq(["cloud"]) }
    it { expect(kind.find("cloud")).to eq(provider) }
  end
end
