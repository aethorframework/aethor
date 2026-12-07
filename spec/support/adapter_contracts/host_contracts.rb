# frozen_string_literal: true

# The adapters that run a tool on the host: they name their command and say whether it is there.
RSpec.shared_examples "a host tool adapter" do |kind|
  it_behaves_like "an adapter of the kind", kind

  it "names its command" do
    expect(described_class.command).to be_a(String).and(satisfy { |name| !name.empty? })
  end
end

RSpec.shared_examples "a package manager adapter" do
  it_behaves_like "a host tool adapter", :package_managers

  it "names the operating systems it serves" do
    expect(described_class.os_keys).to all(be_a(Symbol)).and(satisfy { |keys| !keys.empty? })
  end

  it "says whether it installs several packages at once" do
    expect(described_class.supports_batch_install?).to be(true).or(be(false))
  end
end

RSpec.shared_examples "a runtime manager adapter" do
  it_behaves_like "a host tool adapter", :runtime_managers
end

RSpec.shared_examples "a VCS adapter" do
  it_behaves_like "a host tool adapter", :vcs
end

RSpec.shared_examples "a hook manager adapter" do
  it_behaves_like "a host tool adapter", :hook_managers
end
