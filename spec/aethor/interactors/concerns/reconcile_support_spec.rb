# frozen_string_literal: true

require "aethor/interactors/concerns/reconcile_support"

RSpec.describe Aethor::Interactors::Concerns::ReconcileSupport do
  let(:reconcile) { Aethor::Pipeline::Reconcile }
  let(:root) { "/product" }
  let(:target) { instance_double(reconcile::Target) }
  let(:resources) { [:resource] }

  describe "EntryLine.render" do
    let(:entry) do
      instance_double(
        reconcile::PlanEntry,
        identity: "app:web",
        action: :create,
        observation: Struct.new(:status).new(:absent),
      )
    end

    it "renders identity, action and observed status" do
      expect(described_class::EntryLine.render(entry)).to eq("app:web: create (absent)")
    end
  end

  describe "TargetResources" do
    let(:applied) { instance_double(reconcile::Plan) }

    def request = reconcile::Reconciler::Request.new(product_root: root, target:, resources:, plan: nil)

    before do
      allow(Aethor::Pipeline::ProductRoot).to receive(:current).and_return(root)
      allow(reconcile::DockerizedApps).to receive(:aliases).with(root).and_return(["web"])
      allow(reconcile::Engine).to receive_messages(resources_for: resources, apply: applied)
    end

    it "resolves resources for the target" do
      expect(described_class::TargetResources.for(target)).to eq(resources)
    end

    it "resolves under the current product root with the app aliases" do
      described_class::TargetResources.for(target)
      expect(reconcile::Engine).to have_received(:resources_for).with(root, target:, app_aliases: ["web"])
    end

    it "returns the applied plan for a request built without a precomputed plan" do
      expect(described_class::TargetResources.apply(target)).to eq(applied)
    end

    it "applies a request built without a precomputed plan" do
      described_class::TargetResources.apply(target)
      expect(reconcile::Engine).to have_received(:apply).with(request)
    end
  end
end
