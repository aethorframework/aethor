# frozen_string_literal: true

require "aethor/pipeline/pack/active_profile"

RSpec.describe Aethor::Pipeline::Pack::ActiveProfile do
  include TmpRoot

  include_context "with a contract pack"

  let(:configuration) { Aethor::Pipeline::Pack::Loader.load(root).local_configuration }

  before do
    write_pack
    write_service_manifest("app", {})
    write_variant("lean", capabilities: { "database" => false })
    write_variant("minimal", capabilities: { "cache" => false })
  end

  describe ".name" do
    context "without a stored selection" do
      it "is the default profile" do
        expect(described_class.name(root, configuration:)).to eq("default")
      end
    end
  end

  describe ".switch!" do
    it "stores a variant" do
      described_class.switch!(root, "minimal", configuration:)
      expect(described_class.local_name(root)).to eq("minimal")
    end

    it "refuses a name that is no profile" do
      expect { described_class.switch!(root, "other", configuration:) }
        .to raise_error(Aethor::Pipeline::Pack::ValidationError, /profile other not found/)
    end

    it "refuses a variant that turns off what a service relies on" do
      expect { described_class.switch!(root, "lean", configuration:) }
        .to raise_error(Aethor::Pipeline::Pack::ValidationError, /lean\.yml: turns off capabilities\.database/)
    end

    context "when it refuses" do
      before do
        described_class.switch!(root, "lean", configuration:)
      rescue Aethor::Pipeline::Pack::ValidationError
        nil
      end

      it "stores nothing" do
        expect(described_class.local_name(root)).to be_nil
      end
    end
  end
end
