# frozen_string_literal: true

require "aethor/adapters/runtime/docker"
require "aethor/adapters/runtime/podman"

RSpec.describe Aethor::Pipeline::Runtime::ComposeProjects do
  let(:runner) { Aethor::Support::ProcessRunner }

  describe "#projects_of" do
    it "lists none for a runtime that cannot tell" do
      expect(Aethor::Adapters::Runtime::Podman.projects_of("/work/render/platform.compose.yml")).to eq([])
    end
  end

  describe "#retire" do
    before do
      allow(runner).to receive(:capture).and_return(runner::CaptureResult.new(success: true, stdout: "", stderr: ""))
    end

    it "takes the project down with the Compose command line of the runtime" do
      Aethor::Adapters::Runtime::Docker.retire("shop")
      expect(runner).to have_received(:capture).with("docker", "compose", "-p", "shop", "down")
    end

    it "is true when the runtime took it down" do
      expect(Aethor::Adapters::Runtime::Docker.retire("shop")).to be(true)
    end
  end

  describe "for a runtime that cannot tell" do
    let(:podman) { Aethor::Adapters::Runtime::Podman }

    it "lists no detached container" do
      expect(podman.detached_containers("/work/render/platform.compose.yml", "shop")).to eq([])
    end

    it "lists no leftover image" do
      expect(podman.leftover_images(root: "/work", name: "shop")).to eq([])
    end

    it "lists no volume" do
      expect(podman.project_volumes("shop")).to eq([])
    end
  end

  describe "#remove_images" do
    before do
      allow(runner).to receive(:capture).and_return(runner::CaptureResult.new(success: true, stdout: "", stderr: ""))
    end

    it "removes them with the command of the runtime" do
      Aethor::Adapters::Runtime::Podman.remove_images(%w[shop-core:latest])
      expect(runner).to have_received(:capture).with("podman", "image", "rm", "shop-core:latest")
    end
  end

  describe "#retire_command" do
    it "is the command line of the runtime that takes the project down" do
      expect(Aethor::Adapters::Runtime::Podman.retire_command("shop")).to eq(%w[podman-compose -p shop down])
    end
  end
end
