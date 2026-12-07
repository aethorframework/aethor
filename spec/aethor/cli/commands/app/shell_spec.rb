# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::App::Shell do
  let(:tty) { true }

  def shell_interactor = Aethor::Interactors::Commands::App::Shell

  def resolver = Aethor::Workspace::Apps::AppResolver

  before do
    allow(shell_interactor).to receive(:call).and_return(Interactor::Context.new)
    allow(resolver).to receive(:known?) { |name| name == "orders" }
    allow(resolver).to receive(:resolve_one) { |application: nil| [:ok, application || "cart"] }
    allow($stdin).to receive(:tty?).and_return(tty)
    allow($stdout).to receive(:tty?).and_return(tty)
  end

  it "opens bash in the default application" do
    described_class.start(%w[shell])
    expect(shell_interactor)
      .to have_received(:call)
      .with(hash_including(service: "cart", command: %w[bash]))
  end

  it "opens bash in the named application" do
    described_class.start(%w[shell orders])
    expect(shell_interactor)
      .to have_received(:call)
      .with(hash_including(service: "orders", command: %w[bash]))
  end

  it "runs the given command in the named application" do
    described_class.start(%w[shell orders -- sh -l])
    expect(shell_interactor)
      .to have_received(:call)
      .with(hash_including(service: "orders", command: %w[sh -l]))
  end

  context "when the terminal is not interactive" do
    let(:tty) { false }

    it "refuses to open a shell" do
      expect { described_class.start(%w[shell]) }
        .to raise_error(SystemExit)
        .and output(/#{Regexp.escape(I18n.t('cli.commands.app.shell.errors.non_tty'))}/o).to_stderr
    end
  end
end
