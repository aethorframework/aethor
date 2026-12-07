# frozen_string_literal: true

require "aethor/interactors/steps/init/projects"

RSpec.describe Aethor::Interactors::Steps::Init::Projects do
  let(:report) { instance_double(Aethor::Presenters::Init) }
  let(:namespace) { Aethor::Interactors::Steps }
  let(:first_run) { true }
  let(:present) { [instance_double(Aethor::Config::Entries::Repository)] }
  let(:skills_on) { true }

  def summary(**context)
    text = nil
    allow(report).to receive(:phase) { |_label, _context, &block| text = block.call }
    described_class.call(init_report: report, **context)
    text
  end

  before do
    described_class.flow_steps.each { |step| allow(step).to receive(:call!) }
    allow(Aethor::Workspace::Apps::ProjectInitializer).to receive(:present_entries).and_return(present)
    allow(Aethor::Workspace::Skills::SkillsSource)
      .to receive(:new)
      .and_return(instance_double(Aethor::Workspace::Skills::SkillsSource, enabled?: skills_on))
    allow(namespace::Workstation::Bootstrap::Gate).to receive(:call!) do |context|
      context.initialize_projects = first_run
      context.link_skills = first_run
    end
  end

  it "initializes the projects and links the skills on the first run" do
    summary
    expect(namespace::Repositories::LinkSkills).to have_received(:call!)
  end

  it "says so once the containers started" do
    expect(summary(stack_ready: true)).to eq("initialized, agent skills linked")
  end

  it "says the container steps wait when the containers did not start" do
    expect(summary).to eq("agent skills linked, the rest waits for the containers")
  end

  context "when skills are off" do
    let(:skills_on) { false }

    it "does not name them once the containers started" do
      expect(summary(stack_ready: true)).to eq("initialized")
    end

    it "does not name them while the containers wait" do
      expect(summary).to eq("waiting for the containers")
    end
  end

  context "without a service on disk" do
    let(:present) { [] }

    it "says there is nothing to initialize" do
      expect(summary).to eq("no service on disk to initialize")
    end
  end

  context "when they were already initialized" do
    let(:first_run) { false }

    it "skips them" do
      summary
      expect(namespace::Repositories::InitializeProjects).not_to have_received(:call!)
    end

    it "points at aethor sync" do
      expect(summary).to eq("already initialized (aethor sync refreshes them)")
    end

    it "says nothing about the skipped steps, even with -v" do
      shell = RecordingShell.new
      allow(report).to receive(:phase) { |_label, _context, &block| block.call }
      described_class.call(init_report: report, shell:, options: { verbose: true })
      expect(shell.lines).to be_empty
    end
  end
end
