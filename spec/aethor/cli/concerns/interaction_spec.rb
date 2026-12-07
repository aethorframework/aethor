# frozen_string_literal: true

require "aethor/cli/concerns/interaction"

RSpec.describe Aethor::Cli::Concerns::Interaction do
  let(:prompt) { instance_double(TTY::Prompt, yes?: false) }

  let(:host_class) do
    Class.new do
      include Aethor::Cli::Concerns::Interaction

      attr_reader :options

      def initialize(options, prompt)
        @options = options
        @prompt = prompt
      end
    end
  end

  it "accepts a prompt with --yes" do
    expect(host_class.new({ yes: true }, prompt).prompt_yes?("Go?")).to be(true)
  end

  it "accepts a prompt with --force" do
    expect(host_class.new({ force: true }, prompt).prompt_yes?("Go?")).to be(true)
  end

  it "asks otherwise" do
    expect(host_class.new({}, prompt).prompt_yes?("Go?")).to be(false)
  end

  describe "#prompt" do
    it "shows the chosen answer in the violet of the brand" do
      allow(TTY::Prompt).to receive(:new).and_call_original
      Class.new { include Aethor::Cli::Concerns::Interaction }.new.prompt
      expect(TTY::Prompt)
        .to have_received(:new)
        .with(active_color: an_instance_of(Proc), help_color: an_instance_of(Proc), error_color: an_instance_of(Proc))
    end
  end
end
