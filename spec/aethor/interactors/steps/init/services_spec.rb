# frozen_string_literal: true

require "aethor/interactors/steps/init/services"

RSpec.describe Aethor::Interactors::Steps::Init::Services do
  let(:report) { instance_double(Aethor::Presenters::Init) }

  def cloned(name) = instance_double(Aethor::Config::Entries::Repository, directory_name: name, present?: true)

  def missing(name) = instance_double(Aethor::Config::Entries::Repository, directory_name: name, present?: false)

  def declare(*repos)
    allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive(:entries).and_return(repos)
  end

  def summary
    text = nil
    allow(report).to receive(:phase) { |_label, _context, &block| text = block.call }
    described_class.call(init_report: report)
    text
  end

  before do
    described_class.flow_steps.each { |step| allow(step).to receive(:call!) }
    declare
    allow(Aethor::Config::PackSources).to receive(:declared_skipped_services).and_return([])
  end

  it "clones the missing repositories, then audits them" do
    namespace = Aethor::Interactors::Steps::Repositories
    expect(described_class.flow_steps).to eq([namespace::CloneRepos, namespace::AuditWorkspaceRepos])
  end

  it "names the services" do
    declare(cloned("cart"), cloned("pay"))
    expect(summary).to eq("cart, pay")
  end

  it "names the services it could not clone" do
    declare(cloned("cart"), missing("pay"))
    expect(summary).to eq("cart; not cloned yet: pay")
  end

  it "says when none could be cloned" do
    declare(missing("cart"))
    expect(summary).to eq("none cloned yet (cart)")
  end

  it "names the services this machine skips" do
    declare(cloned("cart"))
    allow(Aethor::Config::PackSources).to receive(:declared_skipped_services).and_return(%w[pay orders])
    expect(summary).to eq("cart; pay, orders skipped")
  end

  it "names only the skipped services when all of them are" do
    allow(Aethor::Config::PackSources).to receive(:declared_skipped_services).and_return(%w[pay])
    expect(summary).to eq("pay skipped")
  end

  it "says when the pack declares none" do
    expect(summary).to eq("none declared in .aethor/workspace.yml")
  end
end
