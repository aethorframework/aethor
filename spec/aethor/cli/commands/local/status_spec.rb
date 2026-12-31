# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Local::Status do
  def status = Aethor::Interactors::Commands::Local::Status

  # Not a terminal unless a context says so: the hooks run the specs in one, where aethor status would stay live.
  before do
    allow($stdout).to receive(:tty?).and_return(false)
    allow(status).to receive(:call).and_return(Interactor::Context.new)
  end

  context "without an application" do
    it "runs status for the whole stack, with the local reconcile target" do
      described_class.start(%w[status])
      expect(status).to have_received(:call).with(hash_including(service: nil, configuration: "local"))
    end
  end

  context "with -v" do
    it "passes the verbose flag on" do
      described_class.start(%w[status -v])
      expect(status).to have_received(:call).with(hash_including(options: hash_including(verbose: true)))
    end
  end

  context "with one application" do
    before do
      allow(Aethor::Workspace::Apps::AppResolver).to receive(:resolve_one).and_return([:ok, "cart"])
    end

    it "runs status for that application" do
      described_class.start(%w[status cart])
      expect(status).to have_received(:call).with(hash_including(service: "cart"))
    end
  end

  context "with the name of an extension's target" do
    let(:target) { Struct.new(:name, :report).new("edge", nil) }

    before do
      allow(Aethor::Workspace::Apps::AppResolver).to receive(:known?).with("edge").and_return(false)
      allow(Aethor::Extensions).to receive(:target).with("edge").and_return(target)
      allow(Aethor::Interactors::Steps::Targets::Detail).to receive(:call).and_return(Interactor::Context.new)
    end

    it "runs the target's status" do
      described_class.start(%w[status edge])
      expect(Aethor::Interactors::Steps::Targets::Detail).to have_received(:call).with(hash_including(target:))
    end
  end

  context "with a service named like a target" do
    before do
      allow(Aethor::Workspace::Apps::AppResolver).to receive_messages(known?: true, resolve_one: [:ok, "edge"])
      allow(Aethor::Extensions).to receive(:target)
    end

    it "runs the service's status" do
      described_class.start(%w[status edge])
      expect(status).to have_received(:call).with(hash_including(service: "edge"))
    end
  end

  context "when stdout is a terminal" do
    let(:live) { instance_double(Aethor::Cli::Live::View, run: nil) }

    before do
      allow($stdout).to receive(:tty?).and_return(true)
      allow(Aethor::Cli::Live::View).to receive(:new).and_return(live)
    end

    it "follows the workspace until Ctrl+C" do
      described_class.start(%w[status])
      expect(live).to have_received(:run)
    end

    it "renders each frame as the status of the whole stack" do
      allow(Aethor::Cli::Live::View).to receive(:new) { |render| render.call && live }
      described_class.start(%w[status])
      expect(status)
        .to have_received(:call)
        .with(hash_including(service: nil, shell: an_instance_of(Aethor::Cli::Live::CapturedShell)))
    end

    context "with --static" do
      before do
        described_class.start(%w[status --static])
      end

      it "does not follow the workspace" do
        expect(live).not_to have_received(:run)
      end

      it "prints the status of the whole stack once" do
        expect(status).to have_received(:call).once.with(hash_including(service: nil))
      end
    end

    context "with one application" do
      before do
        allow(Aethor::Workspace::Apps::AppResolver).to receive(:resolve_one).and_return([:ok, "cart"])
      end

      it "prints once" do
        described_class.start(%w[status cart])
        expect(live).not_to have_received(:run)
      end
    end
  end

  context "when stdout is not a terminal" do
    it "prints once" do
      allow(Aethor::Cli::Live::View).to receive(:new)
      described_class.start(%w[status])
      expect(Aethor::Cli::Live::View).not_to have_received(:new)
    end
  end
end
