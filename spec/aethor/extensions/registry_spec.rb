# frozen_string_literal: true

RSpec.describe Aethor::Extensions::Registry do
  subject(:registry) { described_class.new }

  let(:providers) { Array.new(2) { Class.new { def entries(product_root:) = [product_root] }.new } }

  let(:extension_with_kind) do
    lambda do |name = "one"|
      Aethor::Extensions::Extension.new(name).tap do |extension|
        extension.configuration_kind(**FakeConfigurationKind.attributes)
      end.finish
    end
  end

  let(:build) do
    lambda do |name, **policies|
      Aethor::Extensions::Extension
        .new(name)
        .tap { |extension| policies.each { |key, value| extension.policy(key, value) } }
        .finish
    end
  end

  it "starts without configuration kinds" do
    expect(registry.configuration_kinds).to be_empty
  end

  it "finds a configuration kind by name" do
    registry.add(extension_with_kind.call)
    expect(registry.configuration_kind("fake").directory).to eq("extra")
  end

  it "refuses a second extension that reuses a kind directory" do
    registry.add(extension_with_kind.call("one"))
    expect { registry.add(extension_with_kind.call("two")) }
      .to raise_error(Aethor::Extensions::Error, /configuration kind fake is already registered/)
  end

  it "lists adapters by kind" do
    extension = Aethor::Extensions::Extension.new("one")
    extension.adapters(:provider, String)
    registry.add(extension.finish)
    expect(registry.adapters(:provider)).to eq([String])
  end

  it "refuses a duplicate name" do
    registry.add(build.call("one"))
    expect { registry.add(build.call("one")) }.to raise_error(Aethor::Extensions::Error, /already registered/)
  end

  it "refuses an add after seal" do
    registry.seal
    expect { registry.add(build.call("one")) }.to raise_error(Aethor::Extensions::Error, /after loading/)
  end

  it "reports sealed" do
    registry.seal
    expect(registry).to be_sealed
  end

  it "uses the last explicit policy" do
    registry.add(build.call("one", installation_binding: false))
    registry.add(build.call("two", installation_binding: true))
    expect(registry.policy(:installation_binding)).to be(true)
  end

  it "lists the pack files of every extension" do
    %w[a.yml b.yml].each do |file|
      registry.add(Aethor::Extensions::Extension.new("ext-#{file}").tap { |ext| ext.pack_files(file) }.finish)
    end
    expect(registry.pack_file_names).to eq(%w[a.yml b.yml])
  end

  it "refuses a second extension that owns the same pack file" do
    owning = ->(name) { Aethor::Extensions::Extension.new(name).tap { |ext| ext.pack_files("api.yml") }.finish }
    registry.add(owning.call("one"))
    expect { registry.add(owning.call("two")) }
      .to raise_error(Aethor::Extensions::Error, /pack file api.yml is already registered/)
  end

  it "lists the static site providers of every extension in registration order" do
    providers.each_with_index do |provider, index|
      registry.add(Aethor::Extensions::Extension.new("ext#{index}").tap { |ext| ext.static_sites(provider) }.finish)
    end
    expect(registry.static_site_providers).to eq(providers)
  end
end
