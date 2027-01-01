# frozen_string_literal: true

require "aethor/interactors/commands/local/rebuild"

RSpec.describe Aethor::Interactors::Commands::Local::Rebuild do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil, say: nil) }
  let(:session) { instance_double(AethorKit::Spinner::Session, conclude: nil) }
  let(:built) { Struct.new(:success).new(true) }

  def stack = Aethor::Pipeline::Runtime::PlatformStack

  def engine = Aethor::Pipeline::Runtime::Engine

  def run(service = "cart")
    described_class.call(shell:, service:, spinner_factory: ->(_message) {})
  end

  before do
    allow(stack).to receive_messages(available?: true, running?: true)
    compose = instance_double(Pathname, file?: true, to_s: "compose.yml")
    allow(Aethor::Pipeline::Runtime::Discovery).to receive(:default_compose_path).and_return(compose)
    allow(YAML).to receive(:safe_load_file).and_return({ "services" => { "cart" => {} } })
    allow(engine).to receive(:execute_defaults).and_return(built)
    allow(AethorKit::Spinner::Session).to receive(:new).and_return(session)
    allow(Aethor::Support::Verbosity).to receive(:enabled?).and_return(true)
  end

  context "when the service is listed" do
    before do
      run
    end

    it "builds the image" do
      expect(engine).to have_received(:execute_defaults).with(action: :build, services: ["cart"])
    end

    it "recreates the container" do
      expect(engine).to have_received(:execute_defaults).with(action: :up, services: ["cart"])
    end

    it "reports the rebuild" do
      expect(session).to have_received(:conclude).with(true, "Rebuilt cart — image is up to date.", failure: :error)
    end
  end

  context "when the build fails" do
    let(:built) { Struct.new(:success).new(false) }

    it "fails with the reported rebuild error" do
      expect(run).to have_attributes(error: "unable to rebuild cart", reported: true)
    end

    it "does not recreate the container" do
      run
      expect(engine).not_to have_received(:execute_defaults).with(action: :up, services: ["cart"])
    end
  end

  it "fails when no service is given" do
    expect(run(nil).error).to eq("missing app alias")
  end

  it "fails when the runtime is unavailable" do
    allow(stack).to receive(:available?).and_return(false)
    expect(run.error).to eq(I18n.t("interactors.commands.local.rebuild.unavailable"))
  end

  it "fails when the stack is not running" do
    allow(stack).to receive(:running?).and_return(false)
    expect(run.error).to eq(I18n.t("interactors.commands.local.rebuild.not_running"))
  end

  it "fails when compose does not list the service" do
    expect(run("other").error).to eq("compose service other not found")
  end

  it_behaves_like "a verb that holds the workspace lock" do
    let(:act) { -> { run } }
    let(:writer) { engine }
    let(:write) { :execute_defaults }
  end
end
