# frozen_string_literal: true

RSpec.describe Aethor::Interactors::Commands::Local::Plan do
  include_context "with a seeded pack"

  let(:neutral_message) { "configuration review is not supported by this installation" }

  # The seeded pack lives in a temporary directory, which only the harness may use as a product root.
  around do |example|
    Aethor::Pipeline::ProductRoot.allow_temp_root { example.run }
  end

  def run(configuration)
    Aethor::Pipeline::ProductRoot.with_explicit(root) { described_class.call(configuration:, profile: "default") }
  end

  it "refuses a workspace the installation is not bound to" do
    allow(Aethor::Pipeline::ProductRoot)
      .to receive(:require_pack!)
      .and_raise(Aethor::Workspace::Binding::InstallationError, ["bound to /work/other"])
    expect(run("local").error).to eq("bound to /work/other")
  end

  it "fails a non-local configuration with the neutral message" do
    expect(run("review").error).to eq(neutral_message)
  end

  it "fails a configuration file no installed kind owns with the same message" do
    write_configuration("other/review.yml")
    expect(run("review").error).to eq(neutral_message)
  end

  describe "the listed entries" do
    let(:shell) { instance_double(Thor::Shell::Basic, say: nil, say_status: nil) }
    let(:verbose) { false }

    # A resource that would change (absent) and one that is converged.
    let(:entry) do
      lambda do |identity, action, settled|
        observation = Aethor::Pipeline::Reconcile::Observation.build(identity:, present: settled, matched: settled)
        Aethor::Pipeline::Reconcile::PlanEntry.new(identity:, action:, observation:)
      end
    end

    before do
      entries = [entry.call("runtime/local-stack", :create, false), entry.call("app/cart", :noop, true)]
      plan = Aethor::Pipeline::Reconcile::Plan.build(entries:)
      allow(Aethor::Pipeline::Reconcile::Engine).to receive_messages(plan:, resources_for: [])
      Aethor::Pipeline::ProductRoot.with_explicit(root) do
        described_class.call(configuration: "local", profile: "default", shell:, options: { verbose: })
      end
    end

    it "lists what would change" do
      expect(shell).to have_received(:say).with("runtime/local-stack: create (absent)")
    end

    it "leaves out what would not change" do
      expect(shell).not_to have_received(:say).with(%r{app/cart})
    end

    context "with -v" do
      let(:verbose) { true }

      it "lists every resource" do
        expect(shell).to have_received(:say).with("app/cart: noop (converged)")
      end
    end
  end
end
