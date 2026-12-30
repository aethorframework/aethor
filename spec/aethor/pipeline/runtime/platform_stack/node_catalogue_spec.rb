# frozen_string_literal: true

require "json"
require "aethor/pipeline/runtime/platform_stack/node_catalogue"

RSpec.describe Aethor::Pipeline::Runtime::PlatformStack::NodeCatalogue do
  let(:verbs) { described_class.to_h.fetch(:verbs).to_h { |verb| [verb.fetch(:id), verb] } }

  describe ".to_h" do
    it "carries the version of its shape" do
      expect(described_class.to_h.fetch(:schema_version)).to eq(described_class::SCHEMA_VERSION)
    end

    it "lists the states of a node" do
      expect(described_class.to_h.fetch(:states)).to eq(%w[running starting unhealthy stopped missing])
    end

    it "offers a stopped service Start" do
      expect(verbs.fetch("app_up").fetch(:states)).to include("stopped")
    end

    it "does not offer a stopped service Stop" do
      expect(verbs.fetch("app_down").fetch(:states)).not_to include("stopped")
    end

    it "offers a missing service or capability Start only" do
      expect(verbs.values.select { |verb| verb.fetch(:states).include?("missing") }.map { |verb| verb.fetch(:id) })
        .to contain_exactly("app_up", "capability_up")
    end

    it "gives a verb of the whole workspace no states" do
      expect(verbs.fetch("doctor")).to include(takes: nil, states: [])
    end

    it "marks the verbs that remove something as destructive" do
      expect(verbs.values.select { |verb| verb.fetch(:destructive) }.map { |verb| verb.fetch(:id) })
        .to contain_exactly("down_remove", "profile", "remove_delete")
    end

    it "lists what a verb may take" do
      expect(described_class.to_h.fetch(:takes)).to eq(%w[app capability service profile remote name])
    end

    it "only takes what the list names" do
      expect(verbs.values.filter_map { |verb| verb.fetch(:takes) }.uniq - described_class::TAKES).to be_empty
    end

    it "adds a service by its remote" do
      expect(verbs.fetch("add_remote")).to include(words: %w[add], takes: "remote")
    end

    it "shows what a new service would create before it adds one" do
      expect(verbs.fetch("add_new_dry_run")).to include(words: %w[add --dry-run], takes: "name")
    end

    it "removes a service the workspace lists, cloned or not" do
      expect(verbs.fetch("remove")).to include(words: %w[remove], takes: "service", destructive: false)
    end

    it "deletes the checkout only when asked, without a prompt" do
      expect(verbs.fetch("remove_delete").fetch(:words)).to eq(%w[remove --delete --yes])
    end

    it "offers a service that is starting what it offers one that runs" do
      expect(verbs.values.select { |verb| verb.fetch(:states).include?("running") }
        .all? { |verb| verb.fetch(:states).include?("starting") }).to be(true)
    end

    it "gives a shell, the tests and the debugger of a service to a client as commands to copy" do
      copied = verbs.values.select { |verb| verb.fetch(:interactive) }
      expect(copied.map { |verb| [verb.fetch(:id), verb.fetch(:words)] })
        .to eq([["app_shell", %w[shell]], ["app_test", %w[test]], ["app_debug", %w[debug]]])
    end

    it "does not offer to run anything else as a command to copy" do
      expect(verbs.values.count { |verb| verb.fetch(:interactive) }).to eq(3)
    end

    it "offers the interactive verbs of a service in the states it runs in" do
      expect(verbs.fetch("app_shell").fetch(:states)).to eq(%w[running starting unhealthy])
    end

    it "starts a capability the stack runs only when it is stopped or missing" do
      expect(verbs.fetch("capability_up")).to include(takes: "capability", states: %w[stopped missing])
    end

    it "stops a capability only while it is up" do
      expect(verbs.fetch("capability_down").fetch(:states)).to eq(%w[running starting unhealthy])
    end

    it "restarts a capability that is up or stopped" do
      expect(verbs.fetch("capability_restart").fetch(:states)).to eq(%w[running starting unhealthy stopped])
    end

    it "reads the logs of a capability while it is up" do
      expect(verbs.fetch("capability_logs")).to include(words: %w[logs], takes: "capability")
    end

    it "words each verb of a capability as the verb of a service" do
      pairs = %w[up down restart logs].map { |word| [verbs.fetch("capability_#{word}"), verbs.fetch("app_#{word}")] }
      expect(pairs.all? { |capability, app| capability.fetch(:words) == app.fetch(:words) }).to be(true)
    end

    it "only offers a verb in states of the vocabulary" do
      expect(verbs.values.flat_map { |verb| verb.fetch(:states) } - described_class::STATES).to be_empty
    end
  end

  describe ".json" do
    it "is the catalogue as JSON" do
      expect(JSON.parse(described_class.json)).to eq(JSON.parse(JSON.generate(described_class.to_h)))
    end
  end

  describe ".state_of" do
    it "is unhealthy when the health check says so, even if it runs" do
      expect(described_class.state_of("State" => "running", "Health" => "unhealthy")).to eq("unhealthy")
    end

    it "is starting while the health check has not passed" do
      expect(described_class.state_of("State" => "running", "Health" => "starting")).to eq("starting")
    end

    it "is running for a container that runs" do
      expect(described_class.state_of("State" => "running", "Health" => "healthy")).to eq("running")
    end

    it "is stopped for a container that exists and does not run" do
      expect(described_class.state_of("State" => "exited")).to eq("stopped")
    end
  end
end
