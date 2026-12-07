# frozen_string_literal: true

require "tmpdir"
require "aethor/interactors/steps/workspace/declare_repositories"

RSpec.describe Aethor::Interactors::Steps::Workspace::DeclareRepositories do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:dir) { Dir.mktmpdir("declare-repositories") }
  let(:remotes) { ["git@github.com:acme/cart.git"] }
  let(:replace_sample) { true }
  let(:result) { described_class.call(shell:, remotes:, replace_sample:) }

  def path = File.join(dir, "workspace.yml")

  def sample = File.read(File.expand_path("../../../../../examples/workspace-pack/workspace.yml", __dir__))

  def services = YAML.safe_load_file(path).fetch("services")

  before do
    File.write(path, sample)
    allow(Aethor::Pipeline::Pack::Workspace::Schema).to receive(:config_path).and_return(path)
  end

  after do
    FileUtils.remove_entry(dir)
  end

  context "when the pack was just seeded" do
    before do
      result
    end

    it "replaces the sample services" do
      expect(services.keys).to eq(%w[cart])
    end

    it "names the service after its repository" do
      expect(services.dig("cart", "repository", "remote")).to eq("git@github.com:acme/cart.git")
    end

    it "keeps the rest of the pack" do
      expect(YAML.safe_load_file(path).dig("metadata", "name")).to eq("sample")
    end
  end

  context "with an existing pack" do
    let(:replace_sample) { false }
    let(:remotes) { %w[git@github.com:acme/orders.git git@github.com:example/app.git] }

    before do
      result
    end

    it "appends the new repositories" do
      expect(services.keys).to eq(%w[app orders])
    end

    it "skips a name that is already listed" do
      expect(shell).to have_received(:say_status).with(:warn, /app is already listed/, :yellow)
    end
  end

  context "with a remote that is not scp-like" do
    let(:remotes) { ["https://github.com/acme/cart"] }

    it "fails" do
      expect(result).to be_failure
    end

    it "leaves workspace.yml unchanged" do
      result
      expect(File.read(path)).to eq(sample)
    end
  end
end
