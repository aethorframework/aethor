# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Pack::Workspace::Semantics do
  describe ".validate" do
    subject(:errors) { described_class.validate(document) }

    let(:name) { "sample" }

    let(:document) do
      { metadata: { name: }, services: { app: { repository: { remote: "git@github.com:example/app.git" } } } }
    end

    context "with a name of the product's own" do
      it { is_expected.to be_empty }
    end

    context "with the name aethor" do
      let(:name) { "aethor" }

      it "refuses it" do
        expect(errors).to contain_exactly(a_string_starting_with("metadata.name aethor is reserved"))
      end
    end

    context "with the name aethor in another case, with spaces" do
      let(:name) { " Aethor " }

      it { is_expected.not_to be_empty }
    end
  end
end
