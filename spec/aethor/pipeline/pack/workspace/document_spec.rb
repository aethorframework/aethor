# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Pack::Workspace::Document do
  subject(:document) { described_class.build(raw) }

  let(:raw) do
    {
      apiVersion: "aethorframework.org/v1alpha1",
      metadata: { name: "sample" },
      services: {
        cart: { repository: { remote: "git@github.com:acme/cart.git" } },
        pay: { repository: { remote: "git@github.com:acme/pay.git" } },
      },
    }
  end

  describe "#without" do
    it "drops the named services" do
      expect(document.without(%w[pay]).services.map(&:name)).to eq(%w[cart])
    end

    it "drops them from the repositories too" do
      expect(document.without(%w[pay]).repositories.map(&:repo_alias)).to eq(%w[cart])
    end

    it "keeps the identity" do
      expect(document.without(%w[pay]).metadata.name).to eq("sample")
    end

    it "ignores a name that is not a service" do
      expect(document.without(%w[nope]).services.map(&:name)).to eq(%w[cart pay])
    end

    it "is the document itself when there is nothing to drop" do
      expect(document.without([])).to equal(document)
    end
  end
end
