# frozen_string_literal: true

require "aethor/pipeline/doctor/checks/workspace_standardize"

RSpec.describe Aethor::Pipeline::Doctor::Checks::WorkspaceStandardize do
  let(:unchecked_class) { Aethor::Workspace::Apps::Contract::Standardize::AethorifyInit::Unchecked }

  def audit = Aethor::Workspace::Apps::Contract::Standardize::Audit

  def unchecked_for(reason, detail = nil)
    unchecked_class.new(reason:, detail:)
  end

  def skills
    audit::Requirement.new(domain: :skills, relative_path: ".agents/skills", kind: :symlink, target: "/skills")
  end

  def check(unchecked: nil, **gaps)
    repo = audit::RepoResult.new(
      repo_alias: "orders", path: "/work/orders", missing: [], adapters: [], holds: [], unchecked:, **gaps
    )
    allow(audit).to receive(:audit).and_return(audit::Report.new(repos: [repo]))
    described_class.call
  end

  context "when nothing is missing" do
    it "is ok" do
      expect(check.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
    end

    it "says how many apps meet the contract" do
      expect(check.message).to eq("The present Rails workspace app meets the Aethor standardize contract")
    end
  end

  context "when aethorify would still apply adapters" do
    let(:steps) do
      [
        Aethor::Pipeline::Doctor::NextStep.new(action: "aethorify init, in orders", purpose: "adds guides/agents"),
      ]
    end

    it "warns" do
      expect(check(adapters: %w[container/docker]).status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_WARNING)
    end

    it "names the adapters" do
      expect(check(adapters: %w[container/docker guides/agents]).details)
        .to eq(["orders: missing container/docker and guides/agents"])
    end

    it "names aethorify init as the fix, with what it adds" do
      expect(check(adapters: %w[guides/agents]).next_steps).to eq(steps)
    end

    it "does not send the operator to aethor sync" do
      expect(check(adapters: %w[guides/agents]).next_steps.map(&:action)).not_to include("aethor sync")
    end
  end

  context "when aethorify leaves files alone because the app changed some" do
    let(:finding) { check(holds: [hold]) }

    let(:hold) do
      Aethor::Workspace::Apps::Contract::Standardize::AethorifyInit::Hold.new(
        adapter: "api_docs/rswag_scalar",
        paths: %w[app/docs.rb app/docs.erb],
        changed: %w[app/docs.rb],
      )
    end

    it "warns" do
      expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_WARNING)
    end

    it "names the files and the one the app changed" do
      expect(finding.details).to eq(
        ["orders: aethorify init leaves app/docs.rb and app/docs.erb as they are, because the app changed app/docs.rb"],
      )
    end

    it "says how to take the current templates" do
      expect(finding.next_steps.map(&:action))
        .to eq(["In orders, delete app/docs.rb and app/docs.erb, then aethorify init"])
    end
  end

  context "when the skills are not linked" do
    it "names aethor sync as the fix" do
      expect(check(missing: [skills]).next_steps.map(&:to_h))
        .to eq([{ action: "aethor sync", purpose: "links the skills of orders" }])
    end

    it "does not send the operator to aethorify init" do
      expect(check(missing: [skills]).next_steps.map(&:action).join("\n")).not_to include("aethorify init")
    end

    it "names both fixes when an adapter is missing too" do
      expect(check(missing: [skills], adapters: %w[guides/agents]).next_steps.map(&:action))
        .to eq(["aethor sync", "aethorify init, in orders"])
    end
  end

  context "when aethorify is not installed" do
    let(:finding) { check(unchecked: unchecked_for(:absent)) }

    it "stays ok" do
      expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
    end

    it "says why its files were not checked" do
      expect(finding.message).to include("aethorify is not installed, so its files were not checked")
    end
  end

  context "when aethorify failed in a clone that has other gaps" do
    it "adds the reason once, under the problems" do
      finding = check(adapters: %w[guides/agents], unchecked: unchecked_for(:failed, "config not trusted"))
      expect(finding.details)
        .to include("aethorify could not check orders, so its files were not checked: config not trusted")
    end
  end
end
