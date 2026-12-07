# frozen_string_literal: true

RSpec.describe Aethor::Interactors::Steps::SelfUpdate::UninstallHint do
  let(:fake_spec) { Struct.new(:name, :runtime_dependencies) }
  let(:kind) { :rubygems }
  let(:install_kind) { instance_double(Aethor::Support::InstallKind, kind:) }
  let(:hint) { described_class.new(specifications:, install_kind:) }

  let(:specifications) do
    [
      fake_spec.new("aethor", [Gem::Dependency.new("thor")]),
      fake_spec.new("thor", []),
      fake_spec.new("plugin-a", [Gem::Dependency.new("aethor")]),
      fake_spec.new("plugin-b", [Gem::Dependency.new("plugin-a")]),
    ]
  end

  it "lists dependents first, deepest first, then aethor" do
    expect(hint.command).to eq("gem uninstall plugin-b plugin-a aethor")
  end

  it "names only aethor when nothing depends on it" do
    specifications.pop(2)
    expect(hint.command).to eq("gem uninstall aethor")
  end

  it "lists each dependent once when several versions are installed" do
    specifications << fake_spec.new("plugin-a", [Gem::Dependency.new("aethor")])
    expect(hint.dependents_of("aethor")).to eq(%w[plugin-b plugin-a])
  end

  context "with a development checkout" do
    let(:kind) { :checkout }

    it "has no command" do
      expect(hint.command).to be_nil
    end
  end

  context "with a Bundler installation" do
    let(:kind) { :bundler }

    it "has no command" do
      expect(hint.command).to be_nil
    end
  end
end
