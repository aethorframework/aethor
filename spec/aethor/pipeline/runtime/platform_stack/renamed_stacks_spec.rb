# frozen_string_literal: true

require "aethor/adapters/runtime/docker"
require "aethor/pipeline/runtime/platform_stack"

RSpec.describe Aethor::Pipeline::Runtime::PlatformStack::RenamedStacks do
  let(:docker) { Aethor::Adapters::Runtime::Docker }
  let(:probe) { Aethor::Pipeline::Runtime::PlatformStack::RuntimeProbe }
  let(:compose_file) { "/work/render/platform.compose.yml" }
  let(:available) { true }

  before do
    allow(probe).to receive_messages(available?: available, runtime_id: :docker)
    allow(Aethor::Pipeline::Runtime::ComposeProjectName).to receive(:expanded_path).with(nil).and_return(compose_file)
    allow(Aethor::Pipeline::Pack::Workspace::Namespace).to receive(:current).and_return("shop")
    allow(docker).to receive(:projects_of).with(compose_file).and_return(%w[cart shop])
  end

  describe ".names" do
    it "lists the projects of the workspace's Compose file under another name" do
      expect(described_class.names).to eq(%w[cart])
    end

    context "when the runtime is not reachable" do
      let(:available) { false }

      it "lists none" do
        expect(described_class.names).to eq([])
      end
    end

    context "when workspace.yml has no name" do
      before do
        allow(Aethor::Pipeline::Pack::Workspace::Namespace)
          .to receive(:current)
          .and_raise(Aethor::Pipeline::Pack::Workspace::ValidationError, ["workspace metadata.name must be present"])
      end

      it "lists none" do
        expect(described_class.names).to eq([])
      end
    end
  end

  describe ".of_workspace" do
    it "lists the projects the Compose file of that product root started" do
      allow(docker).to receive(:projects_of).with("/work/cart/render/platform.compose.yml").and_return(%w[cart])
      expect(described_class.of_workspace("/work/cart")).to eq(%w[cart])
    end

    context "when the runtime is not reachable" do
      let(:available) { false }

      it "lists none" do
        expect(described_class.of_workspace("/work/cart")).to eq([])
      end
    end
  end

  describe ".retire" do
    it "is retired when the runtime took the stack down" do
      allow(docker).to receive(:retire).with("cart").and_return(true)
      expect(described_class.retire("cart")).to eq(:retired)
    end

    it "is failed when it did not" do
      allow(docker).to receive(:retire).with("cart").and_return(false)
      expect(described_class.retire("cart")).to eq(:failed)
    end
  end

  describe ".retire_command" do
    it "is the command line the user can run instead" do
      expect(described_class.retire_command("cart")).to eq("docker compose -p cart down")
    end
  end
end
