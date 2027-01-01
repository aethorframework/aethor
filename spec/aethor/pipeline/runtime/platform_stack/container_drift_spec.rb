# frozen_string_literal: true

require "aethor/pipeline/runtime/platform_stack/container_drift"
require "aethor/adapters/runtime/docker"

RSpec.describe Aethor::Pipeline::Runtime::PlatformStack::ContainerDrift do
  include TmpRoot

  let(:inspector) { Aethor::Pipeline::Runtime::PlatformStack::ComposeInspector }
  let(:adapter) { Aethor::Adapters::Runtime::Docker }
  let(:compose) { File.join(root, "compose.yml") }

  before do
    allow(adapter).to receive(:config_hashes).and_return("cart" => "new", "postgres" => "same")
    File.write(compose, "services: {}\n")
    allow(inspector).to receive(:compose_path).and_return(compose)
    allow(Aethor::Pipeline::Runtime::PlatformStack::RuntimeProbe).to receive(:adapter).and_return(adapter)
    described_class::EXPECTED.fetch(:reset) { nil }
  end

  describe ".of" do
    it "names the services whose container has another hash" do
      expect(described_class.of({ "cart" => "old", "postgres" => "same" }, { "cart" => "new", "postgres" => "same" }))
        .to eq(%w[cart])
    end

    it "leaves out a container without a hash" do
      expect(described_class.of({ "cart" => nil }, { "cart" => "new" })).to eq([])
    end

    it "leaves out a service the file does not have" do
      expect(described_class.of({ "gone" => "old" }, { "cart" => "new" })).to eq([])
    end

    it "finds nothing when the runtime cannot say the hashes" do
      expect(described_class.of({ "cart" => "old" }, nil)).to eq([])
    end
  end

  describe ".of_platform_stack" do
    it "compares the containers with the rendered file" do
      expect(described_class.of_platform_stack("cart" => "old", "postgres" => "same")).to eq(%w[cart])
    end

    it "reads the running containers when it is given none" do
      container = { "Service" => "cart", "Labels" => "com.docker.compose.config-hash=old" }
      allow(inspector).to receive(:status).with(output: :json).and_return([:ok, container.to_json])
      expect(described_class.of_platform_stack).to eq(%w[cart])
    end

    it "finds nothing while nothing runs" do
      allow(inspector).to receive(:status).and_return(:missing)
      expect(described_class.of_platform_stack).to eq([])
    end
  end

  describe ".hash_in" do
    it "reads the hash in the runtime's label" do
      expect(described_class.hash_in("com.docker.compose.project=shop,com.docker.compose.config-hash=abc"))
        .to eq("abc")
    end

    it "is nothing for a container without the label" do
      expect(described_class.hash_in("com.docker.compose.project=shop")).to be_nil
    end

    it "is nothing for a runtime without one" do
      allow(adapter).to receive(:config_hash_label).and_return(nil)
      expect(described_class.hash_in("com.docker.compose.config-hash=abc")).to be_nil
    end
  end

  describe ".expected_hashes" do
    it "asks the runtime once while the file is the same" do
      2.times { described_class.expected_hashes }
      expect(adapter).to have_received(:config_hashes).once
    end

    it "asks again when the file changes" do
      described_class.expected_hashes
      File.utime(Time.now + 5, Time.now + 5, compose)
      described_class.expected_hashes
      expect(adapter).to have_received(:config_hashes).twice
    end

    it "is nothing while the stack is not rendered" do
      FileUtils.rm(compose)
      expect(described_class.expected_hashes).to be_nil
    end
  end
end
