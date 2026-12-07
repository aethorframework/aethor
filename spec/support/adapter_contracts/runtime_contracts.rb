# frozen_string_literal: true

# The adapters of a container runtime: they name the runtime and the probes it depends on.
RSpec.shared_examples "a runtime adapter" do
  it_behaves_like "an adapter of the kind", :runtime

  it "names its runtime and its CLI" do
    expect([described_class.runtime_id, described_class.cli_name]).to all(satisfy { |name| !name.to_s.empty? })
  end

  it "lists dependents that answer an availability probe" do
    expect(described_class.dependents).to all(respond_to(:availability))
  end
end
