# frozen_string_literal: true

require "aethor/config/entries/repository"

RSpec.describe Aethor::Config::Entries::Repository do
  subject(:repository) { described_class.new(alias: "orders", remote: "git@github.com:acme/orders-api.git", root:) }

  let(:root) { "/work/shop" }
  let(:labelled) { entry(display_name: "Orders API", description: "Takes and tracks orders.") }

  def entry(**identity)
    described_class.new(alias: "orders", remote: "git@github.com:acme/orders-api.git", root:, **identity)
  end

  describe "#presentation" do
    it "falls back to the service key and no description" do
      expect(repository.presentation).to have_attributes(display_name: "orders", description: nil)
    end

    it "uses the display name and description of the workspace entry" do
      expect(labelled.presentation)
        .to have_attributes(display_name: "Orders API", description: "Takes and tracks orders.")
    end
  end

  describe "identity from the service's aethor.yml" do
    let(:root) { Dir.mktmpdir("repository-identity-") }
    let(:metadata) { "{ name: orders, displayName: Orders, description: Orders of the shop. }" }

    before do
      FileUtils.mkdir_p(File.join(root, "orders"))
      File.write(
        File.join(root, "orders", "aethor.yml"),
        "apiVersion: aethorframework.org/v1\nkind: Service\nmetadata: #{metadata}\nspec: { runtime: rails }\n",
      )
    end

    after do
      FileUtils.remove_entry(root)
    end

    it "takes the display name and description from it" do
      expect(repository.presentation).to have_attributes(display_name: "Orders", description: "Orders of the shop.")
    end

    it "passes them to the service" do
      expect(repository.identity).to eq(display_name: "Orders", description: "Orders of the shop.")
    end

    it "lets the workspace entry override them" do
      expect(labelled.identity).to eq(display_name: "Orders API", description: "Takes and tracks orders.")
    end

    it "takes from the file only what the workspace entry leaves out" do
      expect(entry(display_name: "Orders API").identity)
        .to eq(display_name: "Orders API", description: "Orders of the shop.")
    end

    context "when the file is invalid" do
      let(:metadata) { "{ name: orders, displayName: '' }" }

      it "falls back to the service key" do
        expect(repository.presentation).to have_attributes(display_name: "orders", description: nil)
      end
    end
  end

  describe "#absolute_path" do
    it "is the alias inside the product root" do
      expect(repository.absolute_path).to eq("/work/shop/orders")
    end

    it "does not depend on the repository path of the remote" do
      other = described_class.new(alias: "orders", remote: "git@github.com:other/x.git", root:)
      expect(other.absolute_path).to eq(repository.absolute_path)
    end

    it "falls back to the repository name without an alias" do
      unnamed = described_class.new(remote: "git@github.com:acme/orders-api.git", root:)
      expect(unnamed.absolute_path).to eq("/work/shop/orders-api")
    end

    it "uses the active product root when none is given" do
      allow(Aethor::Pipeline::ProductRoot).to receive(:current).and_return("/active/root")
      active = described_class.new(alias: "orders", remote: "git@github.com:acme/orders.git")
      expect(active.absolute_path).to eq("/active/root/orders")
    end
  end

  describe "#present?" do
    it "is false when the directory does not exist" do
      expect(repository.present?).to be(false)
    end
  end
end
