# frozen_string_literal: true

require "aethor/pipeline/doctor/checks/workspace_manifest"

RSpec.describe Aethor::Pipeline::Doctor::Checks::WorkspaceManifest do
  def audit = Aethor::Workspace::Apps::ServiceManifest::Audit

  def report(*problems)
    repo = audit::RepoResult.new(repo_alias: "orders", path: "/work/orders", problems:)
    audit::Report.new(repos: [repo])
  end

  def check(report)
    allow(audit).to receive(:audit).and_return(report)
    described_class.call
  end

  def problem(kind, detail)
    audit::Problem.new(kind, detail)
  end

  it "is ok when there is no aethor.yml to check" do
    expect(check(audit::Report.new(repos: [])))
      .to have_attributes(status: Aethor::Pipeline::Doctor::Schema::STATUS_OK)
  end

  it "is ok when every file is valid and up to date" do
    expect(check(report).message)
      .to eq("The aethor.yml file of the present Rails workspace app is valid and up to date")
  end

  it "warns about a problem" do
    expect(check(report(problem(:invalid, "x"))))
      .to have_attributes(status: Aethor::Pipeline::Doctor::Schema::STATUS_WARNING)
  end

  it "names the app and what is wrong" do
    expect(check(report(problem(:versions_drift, "declared v1, found v1, v2"))).details)
      .to include("orders: spec.api does not match the OpenAPI documents of swagger/ (declared v1, found v1, v2)")
  end

  it "sends a stale spec.api to aethorify init" do
    expect(check(report(problem(:versions_drift, "x"))).next_steps.map(&:action))
      .to eq(["aethorify init, in orders"])
  end

  it "asks to fix a file the schema rejects" do
    expect(check(report(problem(:invalid, "x"))).next_steps.map(&:action)).to eq(["Fix orders/aethor.yml"])
  end

  it "says what metadata.name to set when it is not the alias" do
    expect(check(report(problem(:name_mismatch, "shop"))).next_steps.map(&:action))
      .to eq(["In orders/aethor.yml, set metadata.name: orders"])
  end
end
