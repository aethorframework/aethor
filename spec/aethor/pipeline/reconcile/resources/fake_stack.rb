# frozen_string_literal: true

module PlatformSpecSupport
  # Records plan-based lifecycle calls like {Aethor::Pipeline::Runtime::PlatformStack}.
  class FakeStack
    attr_reader :calls

    # @param refresh [Boolean]
    # @return [Aethor::Pipeline::Runtime::RenderPlan] the plan LocalStack passes for a stage
    class << self
      def plan(refresh:)
        Aethor::Pipeline::Runtime::RenderPlan.new(refresh:, provision_tls: true, install_ca: false)
      end
    end

    # @param state [Hash] +:available+, +:running+, +:refresh+, +:start+ overrides
    def initialize(**state)
      @state = { available: true, running: false, refresh: :ok, start: :started }.merge(state)
      @calls = []
    end

    def available?
      @state.fetch(:available)
    end

    def running?
      @state.fetch(:running)
    end

    def refresh(plan:)
      @calls << [:refresh, plan]
      @state.fetch(:refresh)
    end

    def start(plan:)
      @calls << [:start, plan]
      @state.fetch(:start)
    end
  end
end
