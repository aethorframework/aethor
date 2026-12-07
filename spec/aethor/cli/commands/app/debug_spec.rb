# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::App::Debug do
  let(:tty) { true }
  let(:project) { :rails }

  let(:repo) do
    Aethor::Config::Entries::Repository.new(alias: "cart", remote: "git@github.com:acme/cart.git", root: "/work")
  end

  def debug_interactor = Aethor::Interactors::Commands::App::Debug

  def resolver = Aethor::Workspace::Apps::AppResolver

  before do
    allow(debug_interactor).to receive(:call).and_return(Interactor::Context.new)
    allow(resolver).to receive(:known?) { |name| name == "cart" }
    allow(resolver).to receive(:resolve_one) { |application: nil| [:ok, application || "cart"] }
    allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive(:present_entries).and_return([repo])
    allow(Aethor::Workspace::Apps::Detector).to receive(:detect).with("/work/cart").and_return(project)
    allow($stdin).to receive(:tty?).and_return(tty)
    allow($stdout).to receive(:tty?).and_return(tty)
  end

  it "opens the Rails console by default in a Rails application" do
    described_class.start(%w[debug cart])
    expect(debug_interactor)
      .to have_received(:call)
      .with(hash_including(service: "cart", command: %w[bin/rails console]))
  end

  it "runs the given command instead of the framework default" do
    described_class.start(%w[debug cart -- bin/rails dbconsole])
    expect(debug_interactor)
      .to have_received(:call)
      .with(hash_including(service: "cart", command: %w[bin/rails dbconsole]))
  end

  context "when the application is not a Rails project" do
    let(:project) { :unknown }

    it "has no framework default to open" do
      expect { described_class.start(%w[debug cart]) }
        .to raise_error(SystemExit)
        .and output(/#{Regexp.escape(I18n.t('cli.commands.app.debug.errors.unsupported'))}/o).to_stderr
    end
  end

  context "when the terminal is not interactive" do
    let(:tty) { false }

    it "refuses to open a session" do
      expect { described_class.start(%w[debug cart]) }
        .to raise_error(SystemExit)
        .and output(/#{Regexp.escape(I18n.t('cli.commands.app.debug.errors.non_tty'))}/o).to_stderr
    end
  end
end
