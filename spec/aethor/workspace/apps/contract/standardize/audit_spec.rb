# frozen_string_literal: true

require "open3"
require "rbconfig"
require "tmpdir"
require "fileutils"
require "aethor/workspace/apps/contract/standardize/audit"

RSpec.describe Aethor::Workspace::Apps::Contract::Standardize::Audit do
  let(:root) { Dir.mktmpdir("audit-") }
  let(:skills) { File.join(root, "skills") }
  let(:app) { File.join(root, "orders") }
  let(:skills_on) { true }

  def init = Aethor::Workspace::Apps::Contract::Standardize::AethorifyInit

  def link_skills
    FileUtils.mkdir_p(File.join(app, ".agents"))
    File.symlink(skills, File.join(app, described_class::SKILLS_PATH))
  end

  def audit_with(adapters: [], unchecked: nil, holds: [])
    allow(Aethor::Workspace::Apps::Contract::Standardize::AethorifyInit).to receive(:call).and_return(
      Aethor::Workspace::Apps::Contract::Standardize::AethorifyInit::Answer.new(adapters:, unchecked:, holds:),
    )
    described_class.for_root(app, repo_alias: "orders")
  end

  before do
    FileUtils.mkdir_p([skills, app])
    source = instance_double(Aethor::Workspace::Skills::SkillsSource, enabled?: skills_on, path: skills)
    allow(Aethor::Workspace::Skills::SkillsSource).to receive(:new).and_return(source)
  end

  after do
    FileUtils.remove_entry(root)
  end

  describe ".for_root" do
    it "asks aethorify about the checkout" do
      audit_with
      expect(init).to have_received(:call).with(app)
    end

    it "is ready when the skills are linked and aethorify has nothing to add" do
      link_skills
      expect(audit_with).to be_ready
    end

    it "is not ready when the skills are not linked" do
      expect(audit_with).not_to be_ready
    end

    it "names the skills when they are not linked" do
      expect(audit_with.missing_domains).to eq(%w[skills])
    end

    context "when skills are off" do
      let(:skills_on) { false }

      it "is ready without the skills link" do
        expect(audit_with).to be_ready
      end
    end

    it "is not ready when aethorify would still apply adapters" do
      link_skills
      expect(audit_with(adapters: %w[guides/agents])).not_to be_ready
    end

    it "names the adapters aethorify would still apply" do
      link_skills
      expect(audit_with(adapters: %w[guides/agents]).missing_domains).to eq(%w[guides/agents])
    end

    it "is ready when aethorify could not say, because nothing is known to be missing" do
      link_skills
      expect(audit_with(unchecked: init::Unchecked.new(reason: :absent, detail: nil))).to be_ready
    end

    it "keeps why aethorify could not say" do
      link_skills
      result = audit_with(unchecked: init::Unchecked.new(reason: :absent, detail: nil))
      expect(result.unchecked).to have_attributes(reason: :absent)
    end
  end

  describe "the files aethorify leaves alone" do
    it "are in the result of the service" do
      hold = init::Hold.new(adapter: "api_docs/rswag_scalar", paths: %w[a b], changed: %w[a])
      expect(audit_with(holds: [hold]).holds).to eq([hold])
    end
  end

  describe "Report" do
    def result(alias_name, adapters: [], holds: [])
      described_class::RepoResult.new(
        repo_alias: alias_name,
        path: "/#{alias_name}",
        missing: [],
        adapters:,
        unchecked: nil,
        holds:,
      )
    end

    it "separates the incomplete repositories" do
      gaps = result("b", adapters: %w[x/y])
      expect(described_class::Report.new(repos: [result("a"), gaps]).incomplete_repos).to eq([gaps])
    end

    it "counts a service with files aethorify leaves alone as incomplete" do
      held = result("c", holds: [init::Hold.new(adapter: "api_docs/rswag_scalar", paths: %w[a b], changed: %w[a])])
      expect(described_class::Report.new(repos: [result("a"), held]).incomplete_repos).to eq([held])
    end
  end

  # Loads only what the doctor check requires, in a fresh process, so a missing
  # require cannot be hidden by files that other specs loaded first.
  describe "loading through the doctor check" do
    let(:script) do
      <<~RUBY
        require "aethor/pipeline/doctor/checks/workspace_standardize"
        print Aethor::Workspace::Apps::Contract::Standardize::Audit.requirements.size
      RUBY
    end

    it "resolves the audit requirements" do
      output, status = Open3.capture2e(
        RbConfig.ruby, "-I", File.expand_path("../../../../../../lib", __dir__), "-e", script
      )
      expect([status.success?, output]).to match([true, /\A\d+\z/])
    end
  end
end
