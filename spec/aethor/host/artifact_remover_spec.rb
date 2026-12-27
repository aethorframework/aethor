# frozen_string_literal: true

require "tmpdir"

RSpec.describe Aethor::Host::ArtifactRemover do
  let(:root) { Dir.mktmpdir("aethor-artifact-remover-") }

  after do
    FileUtils.remove_entry(root) if File.exist?(root)
  end

  it "targets the state, data and configuration directories in that order" do
    xdg = Aethor::Support::XdgHome.new(env: {}, home: "/home/user")
    expect(described_class.targets(xdg).values)
      .to eq(%w[/home/user/.local/state/aethor /home/user/.local/share/aethor /home/user/.config/aethor])
  end

  it "removes an existing directory" do
    FileUtils.mkdir_p(File.join(root, "state", "nested"))
    expect(described_class.remove(File.join(root, "state"))).to eq(:removed)
  end

  it "deletes the directory tree" do
    FileUtils.mkdir_p(File.join(root, "state", "nested"))
    described_class.remove(File.join(root, "state"))
    expect(File).not_to exist(File.join(root, "state"))
  end

  it "reports a missing directory" do
    expect(described_class.remove(File.join(root, "absent"))).to eq(:missing)
  end

  it "reports a failure instead of raising" do
    FileUtils.mkdir_p(File.join(root, "state"))
    allow(FileUtils).to receive(:rm_rf).and_raise(Errno::EACCES)
    expect(described_class.remove(File.join(root, "state"))).to eq(:failed)
  end
end
