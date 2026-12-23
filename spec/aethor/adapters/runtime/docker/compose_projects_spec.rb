# frozen_string_literal: true

require "aethor/adapters/runtime/docker"

RSpec.describe Aethor::Adapters::Runtime::Docker::ComposeProjects do
  let(:runner) { Aethor::Support::ProcessRunner }
  let(:compose_file) { "/work/render/platform.compose.yml" }
  let(:answer) { runner::CaptureResult.new(success: true, stdout: "cart\nshop\ncart\n\n", stderr: "") }

  let(:query) do
    [
      "docker", "ps", "--all",
      "--filter", "label=com.docker.compose.project.config_files=#{compose_file}",
      "--format", '{{.Label "com.docker.compose.project"}}'
    ]
  end

  before do
    allow(runner).to receive(:capture).and_return(answer)
  end

  it "lists each project the Compose file started once" do
    expect(described_class.of(compose_file)).to eq(%w[cart shop])
  end

  it "asks for the containers started from that file, stopped ones included" do
    described_class.of(compose_file)
    expect(runner).to have_received(:capture).with(*query)
  end

  context "when the engine does not answer" do
    let(:answer) { runner::CaptureResult.new(success: false, stdout: "", stderr: "Cannot connect") }

    it "lists none" do
      expect(described_class.of(compose_file)).to eq([])
    end
  end

  def captured(stdout)
    runner::CaptureResult.new(success: true, stdout:, stderr: "")
  end

  describe ".detached_containers" do
    subject(:detached) { described_class.detached_containers(compose_file, "billing") }

    let(:inspected) do
      [
        "/billing-core-1\tbilling\tbilling ",
        "/billing-dwlr-1\tshop\tshop ",
        "/billing-mngr-1\tbilling\tbilling shop ",
        "/billing-sgnr-1\tdefault\tother ",
      ].join("\n")
    end

    before do
      allow(runner)
        .to receive(:capture).with("docker", "ps", "--all", "--quiet", any_args)
        .and_return(captured("a\nb\n"))
      allow(runner)
        .to receive(:capture).with("docker", "network", "ls", any_args)
        .and_return(captured("billing\nother\n"))
      allow(runner).to receive(:capture).with("docker", "inspect", any_args).and_return(captured(inspected))
    end

    it "lists the containers on a network that is gone or that is not the stack's" do
      expect(detached).to eq(%w[billing-dwlr-1 billing-mngr-1 billing-sgnr-1])
    end

    it "inspects only the containers the Compose file started" do
      detached
      expect(runner).to have_received(:capture).with(
        "docker", "ps", "--all", "--quiet", "--filter", "label=com.docker.compose.project.config_files=#{compose_file}"
      )
    end

    context "when the file started no container" do
      before do
        allow(runner).to receive(:capture).with("docker", "ps", "--all", "--quiet", any_args).and_return(captured(""))
      end

      it { is_expected.to eq([]) }
    end
  end

  describe ".leftover_images" do
    subject(:images) { described_class.leftover_images(root: "/work/shop", name: "billing") }

    def root_filter = "label=org.aethorframework.workspace.root=/work/shop"

    def name_filter = "label=org.aethorframework.workspace.name=billing"

    before do
      allow(runner).to receive(:capture)
        .with("docker", "image", "ls", "--filter", root_filter, "--format", "{{.Repository}}:{{.Tag}}")
        .and_return(captured("shop-core:latest\nbilling-core:latest\n<none>:<none>\n"))
      allow(runner).to receive(:capture)
        .with("docker", "image", "ls", "--filter", root_filter, "--filter", name_filter, any_args)
        .and_return(captured("billing-core:latest\n"))
    end

    it "lists the tagged images built for this product root under another name" do
      expect(images).to eq(%w[shop-core:latest])
    end
  end

  describe ".project_volumes" do
    before do
      allow(runner).to receive(:capture).and_return(captured("shop_postgres\nshop_prometheus\n"))
    end

    it "lists the volumes of the project" do
      expect(described_class.project_volumes("shop")).to eq(%w[shop_postgres shop_prometheus])
    end

    it "asks by the Compose project label" do
      described_class.project_volumes("shop")
      expect(runner).to have_received(:capture)
        .with("docker", "volume", "ls", "--quiet", "--filter", "label=com.docker.compose.project=shop")
    end
  end
end
