# frozen_string_literal: true

require "aethor/interactors/commands/local/restart"

RSpec.describe Aethor::Interactors::Commands::Local::Restart do
  let(:stack) { Aethor::Pipeline::Runtime::PlatformStack }
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil, say: nil) }
  let(:session) { instance_double(AethorKit::Spinner::Session, conclude: nil, update: nil) }
  let(:available) { true }
  let(:refreshed) { :refreshed }

  def portal = Aethor::Interactors::Concerns::AppsPortalLink::Portal

  def run(service)
    described_class.call(shell:, service:, spinner_factory: ->(_message) {})
  end

  before do
    allow(stack)
      .to receive_messages(available?: available, refresh: refreshed, restart: :restarted, runtime_name: "docker")
    allow(AethorKit::Spinner::Session).to receive(:new).and_return(session)
    allow(Aethor::Support::Verbosity).to receive(:enabled?).and_return(true)
    allow(portal).to receive(:url).and_return("https://apps.acme.localhost")
  end

  context "when restarting the whole stack" do
    before do
      run(nil)
    end

    it "refreshes compose first" do
      expect(stack).to have_received(:refresh)
    end

    it "restarts every service" do
      expect(stack).to have_received(:restart).with(no_args)
    end

    it "reports the stack restarted" do
      expect(session).to have_received(:conclude).with(true, "Local stack restarted.", failure: :error)
    end

    it "links the apps portal" do
      expect(shell).to have_received(:say_status).with(:portal, "https://apps.acme.localhost", :cyan)
    end
  end

  context "when restarting one service" do
    before do
      run("cart")
    end

    it "restarts only that service" do
      expect(stack).to have_received(:restart).with(service: "cart")
    end
  end

  context "when compose cannot be refreshed" do
    let(:refreshed) { :failed }

    it "fails with the reported restart error" do
      target = I18n.t("interactors.concerns.compose_artifact.local_stack")
      error = I18n.t("interactors.concerns.compose_artifact.failure_error", action: :restart, target:)
      expect(run(nil)).to have_attributes(reported: true, error:)
    end

    it "does not restart" do
      run(nil)
      expect(stack).not_to have_received(:restart)
    end
  end

  context "when the runtime is unavailable" do
    let(:available) { false }

    it "fails with the unavailable error" do
      expect(run(nil).error).to eq(I18n.t("interactors.concerns.compose_artifact.unavailable", name: "docker"))
    end
  end

  it_behaves_like "a verb that holds the workspace lock" do
    let(:act) { -> { run(nil) } }
    let(:writer) { stack }
    let(:write) { :restart }
  end
end
