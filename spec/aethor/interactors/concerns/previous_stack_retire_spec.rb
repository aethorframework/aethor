# frozen_string_literal: true

require "aethor/interactors/concerns/previous_stack_retire"

RSpec.describe Aethor::Interactors::Concerns::PreviousStackRetire do
  subject(:host) { host_class.new(shell) }

  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:stack) { Aethor::Pipeline::Runtime::PlatformStack }
  let(:retired) { :retired }

  let(:host_class) do
    Class.new do
      include Aethor::Interactors::Concerns::PreviousStackRetire

      def initialize(shell)
        @shell = shell
      end

      def say_status(...) = @shell.say_status(...)

      def run(previous) = retire_previous_stacks(previous)
    end
  end

  before do
    allow(stack).to receive_messages(
      stacks_of_workspace: %w[cart],
      retire_renamed_stack: retired,
      retire_renamed_stack_command: "docker compose -p cart down",
    )
  end

  it "stops the stacks of the workspace bound before" do
    host.run("/work/cart")
    expect(stack).to have_received(:retire_renamed_stack).with("cart")
  end

  it "says it stopped them and their volumes stay" do
    host.run("/work/cart")
    expect(shell)
      .to have_received(:say_status)
      .with(:ok, "Stopped cart, the stack of /work/cart, the workspace bound before (its volumes stay)", :green)
  end

  context "when it cannot stop one" do
    let(:retired) { :failed }

    it "says what to run" do
      host.run("/work/cart")
      expect(shell)
        .to have_received(:say_status)
        .with(:warn, a_string_including("Run docker compose -p cart down"), :yellow)
    end
  end
end
