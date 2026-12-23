# frozen_string_literal: true

require "aethor/interactors/steps/workstation/remove_leftovers"

RSpec.describe Aethor::Interactors::Steps::Workstation::RemoveLeftovers do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:answer) { :accepted }
  let(:consent) { instance_double(Aethor::Cli::Consent, remove_leftovers: answer) }
  let(:failed) { [] }

  let(:found) do
    leftovers::Found.new(
      images: %w[shop-core:latest],
      databases: %w[shop_core_development],
      volumes: %w[shop_postgres],
      former: "shop",
    )
  end

  def stack = Aethor::Pipeline::Runtime::PlatformStack

  def leftovers = Aethor::Pipeline::Runtime::PlatformStack::Leftovers

  def run = described_class.call(shell:, consent:)

  before do
    allow(stack).to receive_messages(leftovers: found, remove_leftovers: failed)
  end

  it "lists the images and the databases before it asks" do
    run
    expect(shell)
      .to have_received(:say_status)
      .with(:warn, "Databases of a former name of this workspace: shop_core_development", :yellow)
  end

  it "deletes them when the user accepts" do
    run
    expect(stack).to have_received(:remove_leftovers).with(found)
  end

  it "says the volumes stay" do
    run
    expect(shell)
      .to have_received(:say_status)
      .with(:ok, "Deleted what a former name of this workspace left (its volumes stay)", :green)
  end

  context "when the user declines" do
    let(:answer) { :declined }

    it "deletes nothing" do
      run
      expect(stack).not_to have_received(:remove_leftovers)
    end
  end

  context "without a terminal and without --yes" do
    let(:answer) { :unattended }

    it "deletes nothing" do
      run
      expect(stack).not_to have_received(:remove_leftovers)
    end

    it "gives the command that deletes them" do
      run
      expect(shell).to have_received(:say_status).with(:warn, /aethor doctor --fix --yes/, :yellow)
    end
  end

  context "when something could not be deleted" do
    let(:failed) { %w[shop_core_development] }

    it "names it" do
      run
      expect(shell).to have_received(:say_status).with(:warn, "Could not delete shop_core_development", :yellow)
    end
  end

  context "when only volumes are left" do
    let(:found) { leftovers::Found.new(images: [], databases: [], volumes: %w[shop_postgres], former: "shop") }

    it "asks nothing" do
      run
      expect(consent).not_to have_received(:remove_leftovers)
    end
  end
end
