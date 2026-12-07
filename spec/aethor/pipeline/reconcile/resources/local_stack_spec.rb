# frozen_string_literal: true

require_relative "fake_stack"

RSpec.describe Aethor::Pipeline::Reconcile::Resources::LocalStack do
  let(:stack_state) { {} }
  let(:stack) { PlatformSpecSupport::FakeStack.new(**stack_state) }
  let(:ca_trust) { :skip }
  let(:resource) { described_class.new(stack:, ca_trust:) }

  it "identifies as the local stack" do
    expect(resource.identity).to eq(Aethor::Pipeline::Reconcile::Schema::LOCAL_STACK_IDENTITY)
  end

  describe "#observe and #diff" do
    context "when the runtime is unavailable" do
      let(:stack_state) { { available: false } }

      it "reports an absent stack" do
        expect(resource.observe).to have_attributes(present: false, matched: false, details: { available: false })
      end
    end

    context "when the stack is running" do
      let(:stack_state) { { running: true } }

      it "reports matched" do
        expect(resource.observe)
          .to have_attributes(present: true, matched: true, details: { running: true, available: true })
      end

      it "diffs to :noop" do
        expect(resource.diff(resource.observe)).to eq(:noop)
      end
    end

    it "diffs a stopped stack to :create" do
      expect(resource.diff(resource.observe)).to eq(:create)
    end
  end

  describe "#reconcile" do
    def attempt_create
      resource.reconcile(:create)
    rescue Aethor::Pipeline::Reconcile::Error
      nil
    end

    it "does nothing for :noop" do
      expect(resource.reconcile(:noop)).to eq(:noop)
    end

    it "leaves the stack untouched for :noop" do
      resource.reconcile(:noop)
      expect(stack.calls).to be_empty
    end

    it "reports :created for :create" do
      expect(resource.reconcile(:create)).to eq(:created)
    end

    it "refreshes with a forced plan then starts with a rendered plan" do
      resource.reconcile(:create)
      expect(stack.calls)
        .to eq([[:refresh, stack.class.plan(refresh: true)], [:start, stack.class.plan(refresh: false)]])
    end

    it "maps :update to :updated" do
      expect(resource.reconcile(:update)).to eq(:updated)
    end

    context "with ca_trust :install" do
      let(:ca_trust) { :install }

      it "asks both plans to install the CA" do
        resource.reconcile(:create)
        expect(stack.calls.map { |_, plan| plan.install_ca }).to eq([true, true])
      end
    end

    context "when the runtime is unavailable" do
      let(:stack_state) { { available: false } }

      it "raises" do
        expect { resource.reconcile(:create) }
          .to raise_error(Aethor::Pipeline::Reconcile::Error, /runtime unavailable/)
      end

      it "does not touch the stack" do
        attempt_create
        expect(stack.calls).to be_empty
      end
    end

    context "when refresh fails" do
      let(:stack_state) { { refresh: :failed } }

      it "raises" do
        expect { resource.reconcile(:create) }
          .to raise_error(Aethor::Pipeline::Reconcile::Error, /compose refresh failed/)
      end

      it "does not start" do
        attempt_create
        expect(stack.calls.map(&:first)).to eq([:refresh])
      end
    end

    context "when refresh reports unavailable" do
      let(:stack_state) { { refresh: :unavailable } }

      it "raises" do
        expect { resource.reconcile(:create) }
          .to raise_error(Aethor::Pipeline::Reconcile::Error, /runtime unavailable/)
      end
    end

    context "when start reports unavailable" do
      let(:stack_state) { { start: :unavailable } }

      it "raises" do
        expect { resource.reconcile(:create) }
          .to raise_error(Aethor::Pipeline::Reconcile::Error, /runtime unavailable/)
      end
    end

    context "when start fails" do
      let(:stack_state) { { start: :failed } }

      it "raises with the result" do
        expect { resource.reconcile(:create) }
          .to raise_error(Aethor::Pipeline::Reconcile::Error, /compose start failed.*failed/)
      end
    end
  end
end
