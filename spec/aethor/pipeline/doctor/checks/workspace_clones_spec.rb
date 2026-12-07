# frozen_string_literal: true

require "aethor/pipeline/doctor/checks/workspace_clones"

RSpec.describe Aethor::Pipeline::Doctor::Checks::WorkspaceClones do
  let(:orders) { instance_double(Aethor::Config::Entries::Repository, name: "orders") }
  let(:pay) { instance_double(Aethor::Config::Entries::Repository, name: "pay") }
  let(:status) { Aethor::Pipeline::Doctor::Schema }
  let(:not_cloned) { "declared in workspace.yml, but not cloned in the product root" }

  def check(entries:, missing: [])
    allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive_messages(entries:, missing_entries: missing)
    described_class.call
  end

  it "belongs to the services section" do
    expect(described_class.section).to eq(:services)
  end

  it "is ok when every service is cloned" do
    expect(check(entries: [orders])).to have_attributes(status: status::STATUS_OK, message: /is cloned/)
  end

  it "is ok when workspace.yml declares no services" do
    expect(check(entries: []).message).to eq("workspace.yml declares no services")
  end

  it "warns about a service that is not cloned" do
    expect(check(entries: [orders], missing: [orders]))
      .to have_attributes(status: status::STATUS_WARNING, message: /1 service of workspace.yml is not cloned/)
  end

  it "names each service that is not cloned" do
    expect(check(entries: [orders, pay], missing: [orders, pay]).details)
      .to eq(["orders: #{not_cloned}", "pay: #{not_cloned}"])
  end

  it "sends the user to aethor init" do
    expect(check(entries: [orders, pay], missing: [orders, pay]).next_steps.map(&:to_s))
      .to eq(["aethor init: clones orders, pay"])
  end
end
