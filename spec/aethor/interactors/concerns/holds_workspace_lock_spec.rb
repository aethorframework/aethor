# frozen_string_literal: true

require "aethor/interactors/base"
require "aethor/interactors/concerns/holds_workspace_lock"

RSpec.describe Aethor::Interactors::Concerns::HoldsWorkspaceLock do
  include TmpRoot

  let(:lock_path) { File.join(root, ".aethor", "state", "workspace.lock") }

  let(:step) do
    Class.new(Aethor::Interactors::Base) do
      include Aethor::Interactors::Concerns::HoldsWorkspaceLock

      def call = context.held = holding_workspace { WorkspaceLockFiles.locked?(context.path) }
    end
  end

  def run_in(directory)
    Aethor::Pipeline::ProductRoot.with_explicit(directory) { step.call(path: lock_path) }
  end

  before do
    FileUtils.mkdir_p(File.dirname(lock_path))
    File.write(File.join(root, ".aethor", "workspace.yml"), "name: sample\n")
  end

  it "writes holding the lock" do
    expect(run_in(root).held).to be(true)
  end

  it "lets it go when the step ends" do
    run_in(root)
    expect(WorkspaceLockFiles.locked?(lock_path)).to be(false)
  end

  it "takes no lock outside a workspace" do
    other = File.join(root, "elsewhere")
    FileUtils.mkdir_p(other)
    run_in(other)
    expect(File.exist?(File.join(other, ".aethor"))).to be(false)
  end

  context "when another verb holds the lock" do
    it "fails with the message that names it" do
      WorkspaceLockFiles.held_elsewhere(lock_path) do
        expect(run_in(root)).to have_attributes(success?: false, error: include("aethor down cart (pid 4242)"))
      end
    end

    it "does not write" do
      WorkspaceLockFiles.held_elsewhere(lock_path) do
        expect(run_in(root).held).to be_nil
      end
    end
  end
end
