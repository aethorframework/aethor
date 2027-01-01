# frozen_string_literal: true

require "aethor/presenters/local/status_sections"

RSpec.describe Aethor::Presenters::Local::StatusProblems do
  subject(:problems) { described_class.new(source).all }

  let(:moved) { [] }
  let(:drifted) { [] }
  let(:targets) { [StatusTargets.edge] }

  let(:source) do
    Aethor::Presenters::Local::StatusSections::Source.new(containers: [], services: [], targets:, drifted:, moved:)
  end

  describe "#all" do
    it { is_expected.to eq([]) }

    context "with a render behind its inputs" do
      let(:moved) { %w[.aethor/workspace.yml host.yml] }

      it "says what moved since, and to run aethor up" do
        expect(problems.first).to have_attributes(
          state: :outdated,
          text: "render is older than .aethor/workspace.yml, host.yml",
          command: "aethor up",
        )
      end
    end

    context "with a container behind the render" do
      let(:drifted) { %w[postgres] }

      it "says it runs an older configuration, and to run aethor up" do
        expect(problems.first).to have_attributes(text: "postgres runs an older configuration", command: "aethor up")
      end
    end

    context "with a target that is not healthy" do
      let(:targets) { [StatusTargets.stale_docs] }

      it "says its summary and its fix" do
        expect(problems.first).to have_attributes(state: :stale, command: "aethor rebuild docs")
      end
    end

    context "with each kind of problem" do
      let(:moved) { %w[host.yml] }
      let(:drifted) { %w[postgres] }
      let(:targets) { [StatusTargets.stale_docs] }

      it "says the render first, then the containers, then the targets" do
        expect(problems.map(&:state)).to eq(%i[outdated outdated stale])
      end
    end
  end
end
