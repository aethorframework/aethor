# frozen_string_literal: true

require "aethor/interactors/base"
require "aethor/interactors/concerns/holds_workspace_lock"

RSpec.describe Aethor::Interactors::Concerns::HoldsWorkspaceLock do
  include TmpRoot

  let(:directory) { WorkspaceLockFiles.directory(root) }
  let(:node) { Aethor::Pipeline::Runtime::WorkspaceLock::Claim.of(:node, :exclusive, "cart") }

  let(:step) do
    Class.new(Aethor::Interactors::Base) do
      include Aethor::Interactors::Concerns::HoldsWorkspaceLock

      def call
        context.held = holding_workspace(workspace_claims.stop(service: "cart")) { locked? }
        context.render = holding_render { locked? }
      end

      private

      def locked? = context.locked.call
    end
  end

  def run_in(directory, locked)
    Aethor::Pipeline::ProductRoot.with_explicit(directory) { step.call(locked:) }
  end

  before do
    FileUtils.mkdir_p(File.join(root, ".aethor"))
    File.write(File.join(root, ".aethor", "workspace.yml"), "name: sample\n")
  end

  it "writes holding the locks the step asks for" do
    expect(run_in(root, -> { WorkspaceLockFiles.locked?(self.directory, node) }).held).to be(true)
  end

  it "holds the render while it renders" do
    render = Aethor::Pipeline::Runtime::WorkspaceLock::Claim.of(:render, :exclusive)
    expect(run_in(root, -> { WorkspaceLockFiles.locked?(self.directory, render) }).render).to be(true)
  end

  it "lets them go when the step ends" do
    run_in(root, -> {})
    expect(WorkspaceLockFiles.locked?(directory, node)).to be(false)
  end

  it "takes no lock outside a workspace" do
    other = File.join(root, "elsewhere")
    FileUtils.mkdir_p(other)
    run_in(other, -> {})
    expect(File.exist?(File.join(other, ".aethor"))).to be(false)
  end

  context "when another verb holds one of them" do
    it "fails with the message that names it" do
      WorkspaceLockFiles.held_elsewhere(directory, node) do
        expect(run_in(root, -> {})).to have_attributes(success?: false, error: include("aethor down cart"))
      end
    end

    it "does not write" do
      WorkspaceLockFiles.held_elsewhere(directory, node) do
        expect(run_in(root, -> { :wrote }).held).to be_nil
      end
    end
  end
end
