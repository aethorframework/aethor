# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Resolution::Engine do
  let(:pack_module) { Aethor::Pipeline::Pack }
  let(:product_root) { Aethor::Pipeline::ProductRoot }
  let(:resolution_error) { Aethor::Pipeline::Resolution::ResolutionError }

  describe ".resolve_pack_defaults" do
    before do
      allow(product_root).to receive(:current).and_return(:root)
    end

    context "when the pack resolves" do
      before do
        allow(pack_module::Resolver).to receive(:resolve).with(:root).and_return(:resolved_pack)
        allow(pack_module::DefinitionAdapter).to receive(:to_definition).with(:resolved_pack).and_return(:definition)
      end

      it "returns the definition adapted from the resolved pack" do
        expect(described_class.resolve_pack_defaults).to eq(:definition)
      end
    end

    context "when the pack is invalid" do
      before do
        allow(pack_module::Resolver).to receive(:resolve).and_raise(pack_module::ValidationError, "bad pack")
      end

      it "raises a ResolutionError with the pack message" do
        expect { described_class.resolve_pack_defaults }.to raise_error(resolution_error, "bad pack")
      end
    end

    context "when a binding cannot be adapted" do
      before do
        allow(pack_module::Resolver)
          .to receive(:resolve)
          .and_raise(Aethor::Pipeline::Modules::Bindings::AdapterError, "bad binding")
      end

      it "raises a ResolutionError with the binding message" do
        expect { described_class.resolve_pack_defaults }.to raise_error(resolution_error, "bad binding")
      end
    end
  end

  describe ".resolve_defaults" do
    context "when a pack is present" do
      before do
        allow(product_root).to receive(:require_pack!)
        allow(described_class).to receive(:resolve_pack_defaults).and_return(:definition)
      end

      it "returns the resolved pack definition" do
        expect(described_class.resolve_defaults).to eq(:definition)
      end
    end

    context "when no valid pack is present" do
      before do
        allow(product_root).to receive(:require_pack!).and_raise(pack_module::ValidationError, "no pack")
      end

      it "raises a ResolutionError with the pack message" do
        expect { described_class.resolve_defaults }.to raise_error(resolution_error, "no pack")
      end
    end
  end
end
