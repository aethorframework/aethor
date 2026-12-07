# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Lock::Engine do
  let(:lock_module) { Aethor::Pipeline::Lock }
  let(:definition) { :definition }
  let(:registry) { :registry }
  let(:document) { :document }

  before do
    allow(lock_module::Generator).to receive(:generate).and_return(document)
  end

  describe ".generate" do
    it "returns the document built by the generator" do
      expect(described_class.generate(definition:, registry:)).to eq(document)
    end

    it "passes the definition and registry to the generator" do
      described_class.generate(definition:, registry:)
      expect(lock_module::Generator).to have_received(:generate).with(definition:, registry:)
    end

    it "resolves the default definition and registry when they are omitted" do
      allow(Aethor::Pipeline::Resolution::Engine).to receive(:resolve_defaults).and_return(:default_definition)
      allow(Aethor::Pipeline::Modules::Registry).to receive(:load).and_return(:default_registry)
      described_class.generate
      expect(lock_module::Generator)
        .to have_received(:generate).with(definition: :default_definition, registry: :default_registry)
    end
  end

  describe ".write" do
    it "hands the document and path to the writer" do
      allow(lock_module::Writer).to receive(:write)
      described_class.write(document, path: "aethor.lock")
      expect(lock_module::Writer).to have_received(:write).with(document, path: "aethor.lock")
    end
  end

  describe ".upgrade" do
    before do
      allow(lock_module::Writer).to receive(:write)
    end

    it "returns the regenerated document" do
      expect(described_class.upgrade(path: "aethor.lock", definition:, registry:)).to eq(document)
    end

    it "writes the regenerated document to the path" do
      described_class.upgrade(path: "aethor.lock", definition:, registry:)
      expect(lock_module::Writer).to have_received(:write).with(document, path: "aethor.lock")
    end
  end

  describe ".verify" do
    before do
      allow(lock_module::Comparator).to receive(:drift).with(locked: :locked, current: document).and_return(drift)
    end

    context "without drift" do
      let(:drift) { [] }

      it "returns nothing" do
        expect(described_class.verify(lock: :locked, definition:, registry:)).to be_nil
      end
    end

    context "with drift" do
      let(:drift) { ["image changed"] }

      it "raises a DriftError carrying the differences" do
        expect { described_class.verify(lock: :locked, definition:, registry:) }
          .to raise_error(lock_module::DriftError, "image changed")
      end
    end
  end
end
