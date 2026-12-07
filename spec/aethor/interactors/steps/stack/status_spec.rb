# frozen_string_literal: true

require "aethor/interactors/steps/stack/status"

RSpec.describe Aethor::Interactors::Steps::Stack::Status do
  subject(:result) { described_class.call(shell:) }

  let(:shell) { RecordingShell.new }

  before do
    allow(Aethor::Pipeline::Runtime::PlatformStack).to receive(:status).and_return(:missing)
  end

  context "when nothing has been rendered yet" do
    it "succeeds" do
      expect(result).to be_success
    end

    it "says in one line that nothing runs yet and how to start it" do
      result
      expect(shell.lines).to eq(["        warn  Nothing is running yet: aethor up starts the workspace."])
    end
  end

  context "when compose gives the JSON of its containers" do
    let(:json) do
      {
        "Service" => "cart",
        "Image" => "sample-cart",
        "Status" => "Up 1 minute",
        "State" => "running"
      }.to_json
    end

    before do
      allow(Aethor::Pipeline::Runtime::PlatformStack)
        .to receive(:status)
        .with(service: nil, output: :json)
        .and_return([:ok, json])
      allow(Aethor::Pipeline::Runtime::PlatformStack).to receive(:runtime_name).and_return("docker")
    end

    it "shows the table of the stack" do
      result
      expect(shell.lines.last.lines.last.split).to eq(%w[cart Up 1 minute sample-cart])
    end
  end

  context "when compose cannot give JSON" do
    before do
      allow(Aethor::Pipeline::Runtime::PlatformStack)
        .to receive(:status)
        .with(service: nil, output: :json)
        .and_return(:failed)
      allow(Aethor::Pipeline::Runtime::PlatformStack)
        .to receive(:status)
        .with(service: nil)
        .and_return([:ok, "NAME  IMAGE\nweb-1  nginx\n"])
      allow(Aethor::Pipeline::Runtime::PlatformStack).to receive(:runtime_name).and_return("docker")
    end

    it "shows the table compose prints" do
      result
      expect(shell.lines.last).to eq("NAME  IMAGE\nweb-1  nginx")
    end
  end
end
