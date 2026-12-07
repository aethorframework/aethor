# frozen_string_literal: true

require "aethor/interactors/steps/workspace/rebind"

RSpec.describe Aethor::Interactors::Steps::Workspace::Rebind do
  let(:shell) { instance_double(Thor::Shell::Basic, say: nil, say_status: nil) }
  let(:binding_api) { Aethor::Workspace::Binding::InstallationBinding }
  let(:stack) { Aethor::Pipeline::Runtime::PlatformStack }
  let(:result) { described_class.call(shell:, target: "/new/root") }

  before do
    allow(binding_api).to receive(:rebind!).with("/new/root").and_return(previous: "/old/root", current: "/new/root")
    allow(stack).to receive_messages(stacks_of_workspace: [])
  end

  it "says where the binding moved" do
    result
    expect(shell).to have_received(:say).with(a_string_including("/old/root", "/new/root"))
  end

  it "stops the stacks of the workspace bound before" do
    result
    expect(stack).to have_received(:stacks_of_workspace).with("/old/root")
  end

  context "when nothing was bound before" do
    before do
      allow(binding_api).to receive(:rebind!).and_return(previous: nil, current: "/new/root")
    end

    it "stops no stack" do
      result
      expect(stack).not_to have_received(:stacks_of_workspace)
    end
  end

  context "when the binding was already here" do
    before do
      allow(binding_api).to receive(:rebind!).and_return(previous: "/new/root", current: "/new/root")
    end

    it "stops no stack" do
      result
      expect(stack).not_to have_received(:stacks_of_workspace)
    end
  end

  context "when the binding cannot move" do
    before do
      allow(binding_api).to receive(:rebind!).and_raise(Aethor::Workspace::Binding::InstallationError, ["no pack"])
    end

    it "fails with the reason" do
      expect(result.error).to eq("no pack")
    end

    it "stops no stack" do
      result
      expect(stack).not_to have_received(:stacks_of_workspace)
    end
  end
end
