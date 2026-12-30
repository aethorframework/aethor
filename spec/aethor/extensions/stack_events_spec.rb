# frozen_string_literal: true

require "aethor/extensions/stack_events"

RSpec.describe Aethor::Extensions::StackEvents do
  let(:heard) { [] }
  let(:result) { Struct.new(:success).new(true) }

  let(:listener) do
    log = heard
    Class.new do
      define_method(:starting) { |event| log << [:starting, event.action] }
      define_method(:started) { |event| log << [:started, event.action] }
      define_method(:stopped) { |event| log << [:stopped, event.action] }
      define_method(:changed) { |event| log << [:changed, event.action] }
    end.new
  end

  describe ".around" do
    def run(action, services = [], outcome = result)
      described_class.around(action, services, [listener]) do
        heard << [:ran, action]
        outcome
      end
    end

    it "returns what the action returns" do
      expect(run(:up)).to be(result)
    end

    it "tells the listener before and after a start" do
      run(:up)
      expect(heard).to eq([[:starting, :up], [:ran, :up], [:started, :up], [:changed, :up]])
    end

    it "says started after a restart too" do
      run(:restart)
      expect(heard).to include([:started, :restart])
    end

    it "tells the listener before a restart" do
      run(:restart)
      expect(heard.first).to eq([:starting, :restart])
    end

    it "tells the listener after the stack stopped" do
      run(:stop)
      expect(heard).to eq([[:ran, :stop], [:stopped, :stop], [:changed, :stop]])
    end

    it "tells the listener after the stack was removed" do
      run(:down)
      expect(heard).to include([:stopped, :down])
    end

    it "only says it changed after an action that neither starts nor stops" do
      run(:build)
      expect(heard).to eq([[:ran, :build], [:changed, :build]])
    end

    context "when only some services stop" do
      it "only says it changed" do
        run(:stop, %w[web])
        expect(heard).to eq([[:ran, :stop], [:changed, :stop]])
      end

      it "names the services that stopped" do
        events = []
        listener.define_singleton_method(:changed) { |event| events << event.services }
        run(:stop, %w[web])
        expect(events).to eq([%w[web]])
      end
    end

    context "when the stop fails" do
      it "says nothing after" do
        run(:stop, [], Struct.new(:success).new(false))
        expect(heard).to eq([[:ran, :stop]])
      end
    end

    context "when the start fails" do
      it "says it was starting, and nothing after" do
        run(:up, [], Struct.new(:success).new(false))
        expect(heard).to eq([[:starting, :up], [:ran, :up]])
      end
    end

    context "with a listener that answers only starting" do
      let(:listener) do
        log = heard
        Class.new { define_method(:starting) { |event| log << [:starting, event.action] } }.new
      end

      it "skips the hook it does not answer" do
        run(:down)
        expect(heard).to eq([[:ran, :down]])
      end
    end
  end

  describe Aethor::Extensions::StackEvent do
    describe "#whole_stack?" do
      it "is true with no services" do
        expect(described_class.new(action: :up, services: [])).to be_whole_stack
      end

      it "is false when it names services" do
        expect(described_class.new(action: :up, services: %w[web])).not_to be_whole_stack
      end
    end

    describe "#starting?" do
      it "is true for a restart" do
        expect(described_class.new(action: :restart, services: [])).to be_starting
      end

      it "is false for a build" do
        expect(described_class.new(action: :build, services: [])).not_to be_starting
      end
    end

    describe "#stopping?" do
      it "is true for the whole stack going down" do
        expect(described_class.new(action: :down, services: [])).to be_stopping
      end

      it "is false for one service stopping" do
        expect(described_class.new(action: :stop, services: %w[web])).not_to be_stopping
      end
    end
  end
end
