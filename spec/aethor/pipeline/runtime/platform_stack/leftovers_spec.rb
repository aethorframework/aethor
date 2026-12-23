# frozen_string_literal: true

require "aethor/adapters/runtime/docker"
require "aethor/pipeline/runtime/platform_stack"

RSpec.describe Aethor::Pipeline::Runtime::PlatformStack::Leftovers do
  include TmpRoot

  let(:available) { true }
  let(:listed) { answer("aethor\npostgres\nbilling_core_development\nshop_core_development\nshop_cart_development\n") }

  def docker = Aethor::Adapters::Runtime::Docker

  def runner = Aethor::Support::ProcessRunner

  def compose_path = File.join(root, "render", "platform.compose.yml")

  def answer(stdout)
    runner::CaptureResult.new(success: true, stdout:, stderr: "")
  end

  def refused = runner::CaptureResult.new(success: false, stdout: "", stderr: "")

  def services
    %w[core dwlr].map { |name| instance_double(Aethor::Config::Entries::Repository, name:) }
  end

  before do
    FileUtils.mkdir_p(File.dirname(compose_path))
    File.write(compose_path, "name: billing\n")
    allow(Aethor::Pipeline::Runtime::PlatformStack::RuntimeProbe)
      .to receive_messages(available?: available, runtime_id: :docker)
    allow(Aethor::Pipeline::Runtime::PlatformStack::ComposeInspector).to receive(:compose_path).and_return(compose_path)
    allow(Aethor::Pipeline::Runtime::Discovery).to receive(:default_compose_path).and_return(Pathname(compose_path))
    allow(Aethor::Pipeline::Pack::Workspace::Namespace).to receive(:current).and_return("billing")
    allow(Aethor::Pipeline::ProductRoot).to receive(:current).and_return("/work/shop")
    allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive(:entries).and_return(services)
    allow(docker).to receive_messages(leftover_images: %w[shop-core:latest], project_volumes: %w[shop_postgres])
    allow(runner).to receive(:capture).and_return(listed)
  end

  describe ".find" do
    subject(:found) { described_class.find(former: "shop") }

    it "lists the images built for this product root under another name" do
      expect(found.images).to eq(%w[shop-core:latest])
    end

    it "asks for the images of this product root, keeping those of the current name" do
      found
      expect(docker).to have_received(:leftover_images).with(root: "/work/shop", name: "billing")
    end

    it "lists the databases of the workspace's services under another name" do
      expect(found.databases).to eq(%w[shop_core_development])
    end

    it "lists them in the database service of the stack" do
      found
      expect(runner)
        .to have_received(:capture)
        .with("docker", "compose", "-p", "billing", "-f", compose_path, "exec", "-T", "postgres", "sh", "-c", anything)
    end

    it "lists the volumes of the former name" do
      expect(found.volumes).to eq(%w[shop_postgres])
    end

    context "when the lock has the current name" do
      subject(:found) { described_class.find(former: "billing") }

      it "lists no volume" do
        expect(found.volumes).to eq([])
      end
    end

    context "when the database service does not answer" do
      let(:listed) { refused }

      it "lists no database" do
        expect(found.databases).to eq([])
      end
    end

    context "when the runtime is not reachable" do
      let(:available) { false }

      it "finds nothing" do
        expect(found.any?).to be(false)
      end
    end

    context "when workspace.yml has no valid name" do
      before do
        allow(Aethor::Pipeline::Pack::Workspace::Namespace)
          .to receive(:current)
          .and_raise(Aethor::Pipeline::Pack::Workspace::ValidationError, ["workspace metadata.name must be present"])
      end

      it "finds nothing" do
        expect(found.any?).to be(false)
      end
    end
  end

  describe ".remove" do
    let(:found) do
      described_class::Found.new(
        images: %w[shop-core:latest],
        databases: %w[shop_core_development],
        volumes: %w[shop_postgres],
        former: "shop",
      )
    end

    before do
      allow(docker).to receive(:remove_images).and_return(true)
    end

    it "deletes the images" do
      described_class.remove(found)
      expect(docker).to have_received(:remove_images).with(%w[shop-core:latest])
    end

    it "drops each database in the database service" do
      described_class.remove(found)
      expect(runner).to have_received(:capture).with(*any_args, "dropdb", "shop_core_development")
    end

    it "reports nothing failed" do
      expect(described_class.remove(found)).to eq([])
    end

    context "when a database cannot be dropped" do
      let(:listed) { refused }

      it "reports it" do
        expect(described_class.remove(found)).to eq(%w[shop_core_development])
      end
    end
  end

  describe ".remove_volumes_command" do
    it "is the command of the runtime that deletes them" do
      expect(described_class.remove_volumes_command(%w[shop_postgres])).to eq("docker volume rm shop_postgres")
    end
  end
end
