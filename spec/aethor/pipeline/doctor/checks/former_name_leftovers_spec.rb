# frozen_string_literal: true

require "aethor/boot/community"

RSpec.describe Aethor::Pipeline::Doctor::Checks::FormerNameLeftovers do
  include TmpRoot

  subject(:finding) { described_class.call }

  let(:leftovers) { Aethor::Pipeline::Runtime::PlatformStack::Leftovers }
  let(:lock_path) { File.join(root, "aethor.lock") }
  let(:found) { leftovers::NONE }

  before do
    allow(Aethor::Pipeline::Lock::Schema).to receive(:path).and_return(lock_path)
    allow(Aethor::Pipeline::Runtime::PlatformStack).to receive(:leftovers).and_return(found)
    allow(Aethor::Pipeline::Runtime::PlatformStack)
      .to receive(:remove_volumes_command) { |volumes| "docker volume rm #{volumes.join(" ")}" }
  end

  it "is ok when nothing is left" do
    expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_OK)
  end

  it "belongs to the containers" do
    expect(described_class.section).to eq(:containers)
  end

  context "when the lock records a name" do
    let(:lock) do
      instance_double(
        Aethor::Pipeline::Lock::Document,
        metadata: Aethor::Pipeline::Lock::Document::Metadata.new(
          workspace: "shop",
          platform: "pack",
          profile: "default",
        ),
      )
    end

    before do
      File.write(lock_path, "")
      allow(Aethor::Pipeline::Lock::Parser).to receive(:load).with(lock_path).and_return(lock)
    end

    it "looks for the volumes of that name" do
      finding
      expect(Aethor::Pipeline::Runtime::PlatformStack).to have_received(:leftovers).with(former: "shop")
    end
  end

  context "without a lock" do
    it "looks for no volume" do
      finding
      expect(Aethor::Pipeline::Runtime::PlatformStack).to have_received(:leftovers).with(former: nil)
    end
  end

  context "when images and databases are left" do
    let(:found) do
      leftovers::Found.new(images: %w[shop-core:latest], databases: %w[shop_core_development], volumes: [], former: nil)
    end

    it { expect(finding.status).to eq(Aethor::Pipeline::Doctor::Schema::STATUS_WARNING) }

    it "lists the images" do
      expect(finding.details).to include("Images built under a former name of this workspace: shop-core:latest")
    end

    it "lists the databases" do
      expect(finding.details).to include("Databases of a former name of this workspace: shop_core_development")
    end

    it "offers to delete them with the fix" do
      expect(finding.repairs).to eq(%i[remove_leftovers])
    end
  end

  context "when only volumes are left" do
    let(:found) do
      leftovers::Found.new(images: [], databases: [], volumes: %w[shop_postgres shop_prometheus], former: "shop")
    end

    it "offers no fix, since nothing says the volumes are this workspace's" do
      expect(finding.repairs).to eq([])
    end

    it "gives the command that deletes them" do
      expect(finding.next_steps.map(&:action)).to eq(["docker volume rm shop_postgres shop_prometheus"])
    end

    it "warns that another workspace may have that name" do
      expect(finding.next_steps.first.purpose).to include("another workspace on this machine is called shop")
    end
  end
end
