# frozen_string_literal: true

require "aethor/interactors/concerns/renamed_stack_retire"

RSpec.describe Aethor::Interactors::Concerns::RenamedStackRetire do
  subject(:host) { host_class.new(shell) }

  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:stack) { Aethor::Pipeline::Runtime::PlatformStack }
  let(:retired) { :retired }

  let(:host_class) do
    Class.new do
      include Aethor::Interactors::Concerns::RenamedStackRetire

      def initialize(shell)
        @shell = shell
      end

      def say_status(...) = @shell.say_status(...)

      def run = retire_renamed_stacks
    end
  end

  before do
    allow(stack).to receive_messages(
      renamed_stacks: %w[cart],
      retire_renamed_stack: retired,
      retire_renamed_stack_command: "docker compose -p cart down",
    )
  end

  it "stops the stack of the former name" do
    host.run
    expect(stack).to have_received(:retire_renamed_stack).with("cart")
  end

  def retired_line
    "Stopped cart, the stack of a former name of this workspace (its volumes stay). aethor doctor lists what it left"
  end

  it "says it stopped it, that its volumes stay and where to see what it left" do
    host.run
    expect(shell).to have_received(:say_status).with(:ok, retired_line, :green)
  end

  context "when it cannot stop it" do
    let(:retired) { :failed }

    it "says what to run" do
      host.run
      expect(shell)
        .to have_received(:say_status)
        .with(:warn, a_string_including("Run docker compose -p cart down"), :yellow)
    end
  end

  context "when no stack of a former name is left" do
    before do
      allow(stack).to receive(:renamed_stacks).and_return([])
    end

    it "says nothing" do
      host.run
      expect(shell).not_to have_received(:say_status)
    end
  end
end
