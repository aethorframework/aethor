# frozen_string_literal: true

# What every adapter owes the registry, whatever its kind. The per-kind files in this directory
# add what each kind promises on top. An adapter spec includes the one for its kind:
#
#   it_behaves_like "an ingress adapter"
#
# +kind+ is the id of the kind in Aethor::Adapters::Registry.
RSpec.shared_examples "an adapter of the kind" do |kind|
  let(:registry) { Aethor::Adapters::Registry.default }

  it "answers the #{kind} contract" do
    expect(registry.check_contract(kind, described_class)).to eq(described_class)
  end

  it "is the adapter the registry finds under its id" do
    id = registry.ids(kind).find { |candidate| registry.find(kind, candidate) == described_class }
    expect(id).not_to be_nil
  end
end
