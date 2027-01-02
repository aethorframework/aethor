# frozen_string_literal: true

require "aethor/pipeline/runtime/workspace_claims"

RSpec.describe Aethor::Pipeline::Runtime::WorkspaceClaims do
  subject(:claims) { described_class.new(services:) }

  let(:services) do
    instance_double(
      described_class::Services,
      declared: %w[cart pay],
      nodes: %w[cart pay traefik],
      pick: nil,
    )
  end

  before do
    allow(services).to receive(:closure).with("cart").and_return(%w[cart postgres])
    allow(services).to receive(:closure).with(nil).and_return(%w[cart pay traefik])
    allow(services).to receive(:pick) { |service, otherwise| service ? [service] : otherwise }
  end

  describe "#definition" do
    it "is exclusive by default" do
      expect(WorkspaceClaimSummary.summary(claims.definition)).to eq([[:definition, nil, :exclusive]])
    end

    it "is shared when asked" do
      expect(WorkspaceClaimSummary.summary(claims.definition(:shared))).to eq([[:definition, nil, :shared]])
    end
  end

  describe "#render" do
    it "is the render, exclusive" do
      expect(WorkspaceClaimSummary.summary(claims.render)).to eq([[:render, nil, :exclusive]])
    end
  end

  describe "#start" do
    let(:cart) do
      [
        [:definition, nil, :shared],
        [:node, "cart", :exclusive],
        [:node, "postgres", :exclusive],
        [:checkout, "cart", :shared],
      ]
    end

    let(:whole_stack) do
      [
        [:definition, nil, :shared],
        [:node, "cart", :exclusive],
        [:node, "pay", :exclusive],
        [:node, "traefik", :exclusive],
        [:checkout, "cart", :shared],
        [:checkout, "pay", :shared],
      ]
    end

    it "reads the definition, writes the service and what it depends on, reads its clone" do
      expect(WorkspaceClaimSummary.summary(claims.start(service: "cart"))).to eq(cart)
    end

    it "writes every node and reads every clone for the whole stack" do
      expect(WorkspaceClaimSummary.summary(claims.start)).to eq(whole_stack)
    end
  end

  describe "#stop" do
    it "writes the service alone, not what it depends on" do
      expect(WorkspaceClaimSummary.summary(claims.stop(service: "cart")))
        .to eq([[:definition, nil, :shared], [:node, "cart", :exclusive]])
    end

    it "writes every node for the whole stack" do
      expect(claims.stop.map(&:name)).to eq([nil, "cart", "pay", "traefik"])
    end
  end

  describe "#pull" do
    it "reads the definition and writes every clone" do
      expect(WorkspaceClaimSummary.summary(claims.pull)).to eq(
        [[:definition, nil, :shared], [:checkout, "cart", :exclusive], [:checkout, "pay", :exclusive]],
      )
    end
  end

  describe "#fresh" do
    it "reads the definition, and writes the render, every node and every clone" do
      expect(claims.fresh.map(&:level)).to eq(%i[definition render node node node checkout checkout])
    end

    it "writes the clones exclusive" do
      expect(claims.fresh.select { |item| item.level == :checkout }.map(&:mode)).to eq(%i[exclusive exclusive])
    end
  end

  describe "#change" do
    let(:summary) do
      [
        [:definition, nil, :exclusive],
        [:render, nil, :exclusive],
        [:node, "cart", :exclusive],
        [:checkout, "cart", :exclusive]
      ]
    end

    it "writes the definition, the render, the service's node and its clone" do
      expect(WorkspaceClaimSummary.summary(claims.change("cart"))).to eq(summary)
    end
  end

  describe "#change_without_clone" do
    it "leaves the clone out" do
      expect(claims.change_without_clone("cart").map(&:level)).to eq(%i[definition render node])
    end
  end

  describe "#everything" do
    it "writes every level of the whole workspace" do
      expect(claims.everything.map(&:level).uniq).to eq(%i[definition render node checkout])
    end

    it "takes every node and every clone" do
      expect(claims.everything.filter_map(&:name)).to eq(%w[cart pay traefik cart pay])
    end
  end
end
