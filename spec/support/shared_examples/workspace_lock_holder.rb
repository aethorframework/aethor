# frozen_string_literal: true

# A verb whose steps write the workspace holding its lock ({Aethor::Interactors::Concerns::HoldsWorkspaceLock}). The
# example group gives +act+ (a lambda that runs the verb and returns its context), and +writer+ and +write+: the
# spied object and the message that writes.
RSpec.shared_examples "a verb that holds the workspace lock" do
  include_context "with a workspace without services"

  let(:lock) { Aethor::Pipeline::Runtime::WorkspaceLock }

  before do
    allow(Aethor::Pipeline::ProductRoot).to receive(:pack?).and_return(true)
  end

  it "writes holding the workspace lock" do
    allow(lock).to receive(:hold).and_yield
    act.call
    expect(lock).to have_received(:hold).at_least(:once)
  end

  context "when another verb holds the workspace lock" do
    before do
      holder = lock::Holder.new(pid: 4242, command: "aethor down cart", since: nil, mode: nil)
      allow(lock).to receive(:hold).and_raise(lock::Held.new(holder))
    end

    it "fails with the message that names it" do
      expect(act.call).to have_attributes(success?: false, error: include("aethor down cart (pid 4242)"))
    end

    it "writes nothing" do
      act.call
      expect(writer).not_to have_received(write)
    end
  end
end

# A verb asks for one lock in a workspace. The example group gives +act+, as "a verb that holds the workspace lock"
# does.
RSpec.shared_examples "a verb that takes the lock" do |level:, mode:, name: nil|
  include_context "with a workspace without services"

  let(:lock) { Aethor::Pipeline::Runtime::WorkspaceLock }

  before do
    allow(Aethor::Pipeline::ProductRoot).to receive(:pack?).and_return(true)
    allow(lock).to receive(:hold).and_yield
    act.call
  end

  it "asks for the #{mode} #{[level, name].compact.join(' ')}" do
    expect(lock).to have_received(:hold).with(anything, include(have_attributes(level:, name:, mode:)))
  end
end
