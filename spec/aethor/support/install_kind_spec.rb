# frozen_string_literal: true

require "tmpdir"

RSpec.describe Aethor::Support::InstallKind do
  let(:spec_struct) { Struct.new(:full_gem_path) }
  let(:gem_spec) { spec_struct.new("/gems/home/gems/aethor-0.1.0") }
  let(:checkout) { Dir.mktmpdir("aethor-checkout-") }

  def kind(loaded_spec: gem_spec, env: {}, code_root: "/gems/home/gems/aethor-0.1.0")
    described_class.new(loaded_spec:, gem_dirs: ["/gems/home"], env:, code_root:).kind
  end

  after do
    FileUtils.remove_entry(checkout)
  end

  it "is rubygems when aethor runs from a gem directory" do
    expect(kind).to eq(:rubygems)
  end

  it "is bundler when a Gemfile governs a gem install" do
    expect(kind(env: { "BUNDLE_GEMFILE" => "/app/Gemfile" })).to eq(:bundler)
  end

  it "is checkout for a git working tree outside the gem path" do
    FileUtils.mkdir_p(File.join(checkout, ".git"))
    expect(kind(loaded_spec: nil, code_root: checkout)).to eq(:checkout)
  end

  it "is checkout for a working tree run through Bundler" do
    FileUtils.mkdir_p(File.join(checkout, ".git"))
    expect(kind(loaded_spec: nil, env: { "BUNDLE_GEMFILE" => "x" }, code_root: checkout)).to eq(:checkout)
  end

  it "is unknown without a gem, a working tree or a Gemfile" do
    expect(kind(loaded_spec: nil, code_root: checkout)).to eq(:unknown)
  end

  it "exposes the code root" do
    expect(described_class.new(code_root: checkout).root).to eq(checkout)
  end
end
