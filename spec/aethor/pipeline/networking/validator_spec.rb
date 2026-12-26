# frozen_string_literal: true

require "aethor/boot/community"

# The pack that `aethor init` copies must pass the networking checks of `aethor doctor`.
RSpec.describe Aethor::Pipeline::Networking::Validator do
  include_context "with a seeded pack"

  let(:product_root) { Aethor::Pipeline::ProductRoot }

  def sample_graph
    product_root.allow_temp_root do
      product_root.with_explicit(root) { Aethor::Pipeline::Graph::Builder.build_defaults }
    end
  end

  describe "with the seeded sample pack" do
    it "finds no networking errors" do
      expect(described_class.validate(sample_graph)).to eq([])
    end

    it "routes the platform network to the declared ingress module" do
      routes = sample_graph.outgoing_edges("network:platform", kind: :routes).map(&:to_id)
      expect(routes).to include("module:traefik")
    end

    it "has the tls secret the ingress certificates come from" do
      expect(sample_graph.node("secret:tls")).not_to be_nil
    end
  end

  describe "with ingress and no tls capability" do
    before do
      make_legacy_pack
      local = File.join(pack_dir, "local.yml")
      File.write(local, File.read(local).gsub(/^    tls:\n      module: mkcert\n/, ""))
    end

    it "asks for a tls capability" do
      expect(described_class.validate(sample_graph)).to include(a_string_including("resolves no tls capability"))
    end
  end
end
