# frozen_string_literal: true

require "aethor/interactors/steps/workspace/seed"

RSpec.describe Aethor::Interactors::Steps::Workspace::Seed do
  let(:shell) { instance_double(Thor::Shell::Basic, say: nil, say_status: nil) }
  let(:initializer) { Aethor::Pipeline::Pack::Initializer }
  let(:bound_roots) { %w[/old/root /new/root] }
  let(:options) { {} }
  let(:result) { described_class.call(shell:, options:) }

  before do
    allow(Aethor::Pipeline::ProductRoot).to receive(:current).and_return("/new/root")
    allow(initializer).to receive(:call).and_return("/new/root/.aethor")
    allow(Aethor::Pipeline::Pack::Loader).to receive(:load).and_return(SeedBundle.named("sample"))
    allow(Aethor::Workspace::Binding::InstallationState).to receive(:bound_root).and_return(*bound_roots)
    allow(Aethor::Pipeline::Runtime::PlatformStack).to receive(:stacks_of_workspace).and_return([])
  end

  it "keeps the binding by default" do
    result
    expect(initializer).to have_received(:call).with("/new/root", mode: :create, binding: :keep)
  end

  context "with --rebind" do
    let(:options) { { rebind: true } }

    it "asks the initializer to move the binding" do
      result
      expect(initializer).to have_received(:call).with("/new/root", mode: :create, binding: :move)
    end
  end

  context "when the seed moved the binding" do
    it "says where it moved from and to" do
      result
      expect(shell)
        .to have_received(:say_status)
        .with(:rebind, "Installation binding moved from /old/root to /new/root", :yellow)
    end

    it "stops the stacks of the workspace bound before" do
      result
      expect(Aethor::Pipeline::Runtime::PlatformStack).to have_received(:stacks_of_workspace).with("/old/root")
    end
  end

  context "when the binding did not change" do
    let(:bound_roots) { ["/new/root", "/new/root"] }

    it "does not report a move" do
      result
      expect(shell).not_to have_received(:say_status).with(:rebind, anything, anything)
    end
  end

  context "when nothing was bound before" do
    let(:bound_roots) { [nil, "/new/root"] }

    it "does not report a move" do
      result
      expect(shell).not_to have_received(:say_status).with(:rebind, anything, anything)
    end
  end
end
