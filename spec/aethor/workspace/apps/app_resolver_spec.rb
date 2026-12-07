# frozen_string_literal: true

require "aethor/workspace/apps/app_resolver"

RSpec.describe Aethor::Workspace::Apps::AppResolver do
  let(:listed) { [cart, orders] }
  let(:present) { [cart] }

  let(:cart) do
    Aethor::Config::Entries::Repository.new(alias: "cart", remote: "git@github.com:acme/cart.git", root: "/work")
  end

  let(:orders) do
    Aethor::Config::Entries::Repository.new(alias: "orders", remote: "git@github.com:acme/orders.git", root: "/work")
  end

  before do
    allow(Aethor::Workspace::Repositories::RepositoryCatalog)
      .to receive_messages(entries: listed, present_entries: present)
  end

  describe ".resolve" do
    it "accepts a listed application" do
      expect(described_class.resolve(application: "orders", cwd: "/elsewhere")).to eq([:ok, "orders"])
    end

    it "refuses an application workspace.yml does not list" do
      expect(described_class.resolve(application: "billing", cwd: "/elsewhere")).to eq(:unknown)
    end

    it "uses the checkout around cwd" do
      expect(described_class.resolve(cwd: "/work/cart/app/models")).to eq([:ok, "cart"])
    end

    it "reports outside every checkout" do
      expect(described_class.resolve(cwd: "/elsewhere")).to eq(:outside)
    end
  end

  describe ".resolve_one" do
    it "falls back to the only cloned application" do
      expect(described_class.resolve_one(cwd: "/elsewhere")).to eq([:ok, "cart"])
    end

    context "with several cloned applications" do
      let(:present) { [cart, orders] }

      it "asks for a name outside every checkout" do
        expect(described_class.resolve_one(cwd: "/elsewhere")).to eq(:outside)
      end
    end

    context "with nothing cloned" do
      let(:present) { [] }

      it "reports that there is no application" do
        expect(described_class.resolve_one(cwd: "/elsewhere")).to eq(:none)
      end
    end
  end

  describe ".known?" do
    it "knows the services of workspace.yml" do
      expect(described_class.known?("orders")).to be(true)
    end

    it "does not know other names" do
      expect(described_class.known?("spec/models")).to be(false)
    end
  end
end
