# frozen_string_literal: true

require "aethor/interactors/steps/stack/frame"

RSpec.describe Aethor::Interactors::Steps::Stack::Frame do
  subject(:result) { described_class.call(shell:, options:) }

  let(:shell) { RecordingShell.new }
  let(:options) { {} }
  let(:outcome) { [:ok, ComposeJson.stack.map(&:to_json).join("\n")] }
  let(:facts) { Aethor::Workspace::StatusFacts }
  let(:drifted) { [] }

  def plain = StatusRows.plain(shell.lines.join("\n").lines(chomp: true))

  before do
    allow(Aethor::Pipeline::Runtime::PlatformStack).to receive(:status).with(output: :json).and_return(outcome)
    allow(facts).to receive_messages(
      workspace_name: "acme",
      profile: "default",
      services: %w[cart pay],
      targets: [StatusTargets.edge],
      drifted: drifted,
      moved: [],
    )
    allow(Aethor::Interactors::Concerns::AppsPortalLink::Portal)
      .to receive(:url)
      .and_return("https://acme.localhost/")
    allow(Aethor::Interactors::Steps::Stack::Status).to receive(:call!)
  end

  context "when compose gives the JSON of its containers" do
    it "succeeds" do
      expect(result).to be_success
    end

    it "titles the frame with the workspace and its profile" do
      result
      expect(plain.first).to end_with("acme · default")
    end

    it "gives the address of the workspace while its stack runs" do
      result
      expect(plain[1]).to eq("   workspace  https://acme.localhost/")
    end

    it "shows the host's table and the workspace's" do
      result
      expect(plain.map { |line| line.split.first }).to include("HOST", "WORKSPACE")
    end

    it "lists a service that has no container yet" do
      result
      expect(plain).to include(a_string_matching(/○ pay\s+Not created/))
    end

    it "says the rest without the table of the stack" do
      result
      expect(Aethor::Interactors::Steps::Stack::Status).not_to have_received(:call!)
    end
  end

  context "when nothing of the stack runs" do
    let(:outcome) { [:ok, ComposeJson.container("cart", "Exited (0)", "State" => "exited").to_json] }

    it "gives no address of the workspace, which nothing serves" do
      result
      expect(plain).not_to include(a_string_including("https://acme.localhost/"))
    end
  end

  context "with a container behind the render" do
    let(:drifted) { %w[traefik] }

    it "says it under the tables, with the command that fixes it" do
      result
      expect(plain.last).to eq("    outdated  traefik runs an older configuration. Run: aethor up")
    end
  end

  context "with -v" do
    let(:options) { { verbose: true } }

    it "shows every column of the containers" do
      result
      expect(plain.find { |line| line.start_with?("WORKSPACE") }.split)
        .to eq(%w[WORKSPACE NAME IMAGE COMMAND CREATED STATUS PORTS])
    end
  end

  context "when nothing has been rendered yet" do
    let(:outcome) { :missing }

    it "still shows the services, none created" do
      result
      expect(plain).to include(a_string_matching(/○ cart\s+Not created/))
    end

    it "lets the table of the stack say nothing runs yet" do
      result
      expect(Aethor::Interactors::Steps::Stack::Status).to have_received(:call!)
    end
  end

  context "when the runtime gives no JSON" do
    let(:outcome) { :unavailable }

    it "shows the title alone, with no address while nothing answers" do
      result
      expect(plain.size).to eq(1)
    end

    it "lets the table of the stack say why" do
      result
      expect(Aethor::Interactors::Steps::Stack::Status).to have_received(:call!)
    end
  end
end
