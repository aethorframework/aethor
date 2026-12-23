# frozen_string_literal: true

require "aethor/adapters/runtime/docker"
require "aethor/pipeline/runtime/platform_stack"

RSpec.describe Aethor::Pipeline::Runtime::PlatformStack::DetachedContainers do
  include TmpRoot

  let(:docker) { Aethor::Adapters::Runtime::Docker }
  let(:probe) { Aethor::Pipeline::Runtime::PlatformStack::RuntimeProbe }
  let(:compose_path) { File.join(root, "render", "platform.compose.yml") }
  let(:available) { true }

  before do
    allow(probe).to receive_messages(available?: available, runtime_id: :docker)
    allow(Aethor::Pipeline::Runtime::PlatformStack::ComposeInspector).to receive(:compose_path).and_return(compose_path)
    allow(Aethor::Pipeline::Runtime::Discovery).to receive(:default_compose_path).and_return(Pathname(compose_path))
    allow(docker).to receive(:detached_containers).and_return(%w[billing-core-1])
  end

  context "when the stack is rendered" do
    before do
      FileUtils.mkdir_p(File.dirname(compose_path))
      File.write(compose_path, "name: billing\n")
    end

    it "lists the containers of the stack off its network" do
      expect(described_class.names).to eq(%w[billing-core-1])
    end

    it "checks them against the network of the rendered stack" do
      described_class.names
      expect(docker).to have_received(:detached_containers).with(compose_path, "billing")
    end

    context "when the runtime is not reachable" do
      let(:available) { false }

      it "lists none" do
        expect(described_class.names).to eq([])
      end
    end
  end

  context "when nothing is rendered" do
    it "lists none" do
      expect(described_class.names).to eq([])
    end
  end
end
