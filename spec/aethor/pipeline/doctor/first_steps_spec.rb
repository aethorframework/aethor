# frozen_string_literal: true

require "aethor/pipeline/doctor/first_steps"

RSpec.describe Aethor::Pipeline::Doctor::FirstSteps do
  let(:services) { [] }
  let(:running) { false }

  def service(present) = instance_double(Aethor::Config::Entries::Repository, present?: present)

  def actions = described_class.call.map(&:action)

  before do
    allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive(:entries).and_return(services)
    allow(Aethor::Pipeline::Runtime::PlatformStack).to receive(:running?).and_return(running)
  end

  it "adds the first service when the workspace has none" do
    expect(actions).to eq(["aethor add git@github.com:org/repo.git", "aethor help"])
  end

  it "says what each step does" do
    expect(described_class.call.first.purpose).to eq("adds the first service of the workspace")
  end

  context "with services not cloned yet" do
    let(:services) { [service(false)] }

    it "clones them with init" do
      expect(actions.first).to eq("aethor init")
    end
  end

  context "with services cloned and nothing running" do
    let(:services) { [service(true)] }

    it "starts them" do
      expect(actions.first).to eq("aethor up")
    end
  end

  context "with the stack running" do
    let(:services) { [service(true)] }
    let(:running) { true }

    it "shows what runs" do
      expect(actions.first).to eq("aethor status")
    end
  end
end
