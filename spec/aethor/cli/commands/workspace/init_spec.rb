# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Workspace::Init do
  def init = Aethor::Interactors::Commands::Workspace::Init

  before do
    allow(init).to receive(:call).and_return(Interactor::Context.new)
  end

  context "when run without options" do
    it "runs the init interactor" do
      described_class.start(%w[init])
      expect(init).to have_received(:call)
    end
  end

  context "when run with remotes" do
    let(:remotes) { %w[git@github.com:acme/cart.git git@github.com:acme/orders.git] }

    it "passes them to the interactor" do
      described_class.start(["init", *remotes])
      expect(init).to have_received(:call).with(hash_including(remotes:))
    end

    it "passes none when there are none" do
      described_class.start(%w[init])
      expect(init).to have_received(:call).with(hash_including(remotes: []))
    end
  end

  context "when run with options" do
    let(:argv) { %w[init --profile minimal --yes --rebind] }

    before do
      described_class.start(argv)
    end

    it "passes --profile through the options" do
      expect(init).to have_received(:call).with(hash_including(options: hash_including("profile" => "minimal")))
    end

    it "passes --yes and --rebind through the options" do
      expect(init).to have_received(:call)
        .with(hash_including(options: hash_including("yes" => true, "rebind" => true)))
    end
  end

  context "when the interactor halts" do
    let(:halted) do
      Interactor::Context.new(halted: true).tap do |context|
        context.fail!
      rescue Interactor::Failure
        nil
      end
    end

    before do
      allow(init).to receive(:call).and_return(halted)
    end

    it "returns without output" do
      expect { described_class.start(%w[init]) }.not_to output.to_stderr
    end
  end
end
