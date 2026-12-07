# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Kinds do
  it "gives each kind a unique id" do
    ids = described_class::ALL.map(&:id)
    expect(ids).to eq(ids.uniq)
  end

  it "has a kind for each capability that stands for a catalog module" do
    expect(described_class::SERVICES - described_class::ALL.map(&:id)).to be_empty
  end

  it "asks every capability kind for the service contract" do
    service_kinds = described_class::ALL.select { |kind| described_class::SERVICES.include?(kind.id) }
    expect(service_kinds).to all(satisfy { |kind| (described_class::SERVICE - kind.contract).empty? })
  end

  it "points every built-in adapter at a file under lib/aethor/adapters" do
    paths = described_class::ALL.flat_map { |kind| kind.built_in.values.map(&:first) }
    expect(paths).to all(satisfy { |path| File.file?(File.join(REPO_ROOT, "lib/aethor/adapters", "#{path}.rb")) })
  end
end
