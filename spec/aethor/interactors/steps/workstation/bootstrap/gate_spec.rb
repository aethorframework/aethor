# frozen_string_literal: true

require "aethor/interactors/steps/workstation/bootstrap/gate"

RSpec.describe Aethor::Interactors::Steps::Workstation::Bootstrap::Gate do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:marked) { false }
  let(:result) { described_class.call(shell:) }

  before do
    allow(Aethor::Workspace::BootstrappedMarker).to receive(:marked?).and_return(marked)
  end

  it "initializes the projects on the first run" do
    expect(result.initialize_projects).to be(true)
  end

  it "links the agent skills on the first run" do
    expect(result.link_skills).to be(true)
  end

  context "when the workspace was already initialized" do
    let(:marked) { true }

    it "skips project init" do
      expect(result.initialize_projects).to be(false)
    end

    it "skips the agent skills" do
      expect(result.link_skills).to be(false)
    end

    it "points at aethor sync" do
      result
      expect(shell).to have_received(:say_status).with(:ok, /aethor sync/, :green)
    end
  end
end
