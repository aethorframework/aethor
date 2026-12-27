# frozen_string_literal: true

require "aethor/extensions/capabilities"

RSpec.describe Aethor::Extensions::Capabilities do
  include TmpRoot

  include_context "with a contract pack"

  let(:docs) { { "renderer" => "scalar" } }
  let(:contract) { Data.define { def errors(_value) = [] }.new }

  before do
    Aethor::Extensions.register("docs") { |extension| extension.capability_kind(:docs, contract) }
    capabilities["docs"] = docs
    write_pack
  end

  around do |example|
    CommunitySpecHelpers::ExtensionsReset.new.call { example.run }
  end

  describe ".for" do
    it "gives what the workspace declares" do
      expect(described_class.for(root, :docs)).to eq(docs)
    end

    it "gives nothing for a capability the workspace does not declare" do
      expect(described_class.for(root, :mail)).to be_nil
    end

    context "with the variant this machine selected turning it off" do
      before do
        write_variant("lean", capabilities: { "docs" => false })
        select_profile("lean")
      end

      it { expect(described_class.for(root, :docs)).to be_nil }
    end

    context "with the variant this machine selected changing it" do
      before do
        write_variant("lean", capabilities: { "docs" => { "renderer" => "rapidoc" } })
        select_profile("lean")
      end

      it { expect(described_class.for(root, "docs")).to eq("renderer" => "rapidoc") }
    end
  end

  it "leaves the kind out of the profile's bindings" do
    expect(Aethor::Pipeline::Pack::LocalSource.raw(root).dig(:profiles, :default)).not_to have_key(:docs)
  end
end
