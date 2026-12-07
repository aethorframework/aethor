# frozen_string_literal: true

require_relative "compose_platform_context"

RSpec.describe Aethor::Pipeline::Runtime, "#requests" do
  include_context "with platform compose elsewhere"

  describe Aethor::Pipeline::Runtime::ExecuteRequest do
    let(:fixed_args) { { up: %w[up -d], down: %w[down], build: %w[build] } }
    let(:request) { described_class.new(action: :up, artifact_path: "/x/a.yml", services: %w[web db]) }

    describe "construction" do
      it "defaults services and volumes and symbolizes the action" do
        expect(described_class.new(action: "down", artifact_path: "a.yml"))
          .to have_attributes(action: :down, services: [], volumes: :keep)
      end

      it "wraps a single service in an array" do
        expect(described_class.new(action: :up, artifact_path: "a.yml", services: "web").services).to eq(["web"])
      end
    end

    describe "#process_argv" do
      it "builds compose argv with action and services" do
        expect(request.process_argv(fixed_args:)).to eq(%w[-f /x/a.yml up -d web db])
      end

      it "uses keep purge argv by default" do
        purge = described_class.new(action: :purge, artifact_path: "/x/a.yml")
        expect(purge.process_argv(fixed_args:)).to eq(%w[-f /x/a.yml down --rmi local])
      end

      it "uses the volume-removing purge argv" do
        purge = described_class.new(action: :purge, artifact_path: "/x/a.yml", volumes: :remove)
        expect(purge.process_argv(fixed_args:)).to eq(%w[-f /x/a.yml down --rmi all --volumes])
      end

      it "raises for an unknown action" do
        unknown = described_class.new(action: :explode, artifact_path: "/x/a.yml")
        expect { unknown.process_argv(fixed_args:) }
          .to raise_error(Aethor::Pipeline::Runtime::RuntimeError, /unknown runtime action explode/)
      end
    end

    describe "#quiet_process_argv" do
      it "adds quiet progress and quiet up flags for up" do
        expect(request.quiet_process_argv(fixed_args:))
          .to eq(%w[--progress quiet -f /x/a.yml up -d --quiet-pull --quiet-build web db])
      end

      it "adds quiet progress without up flags for build" do
        build = described_class.new(action: :build, artifact_path: "/x/a.yml")
        expect(build.quiet_process_argv(fixed_args:)).to eq(%w[--progress quiet -f /x/a.yml build])
      end

      it "adds no quiet flags for down" do
        down = described_class.new(action: :down, artifact_path: "/x/a.yml")
        expect(down.quiet_process_argv(fixed_args:)).to eq(%w[-f /x/a.yml down])
      end
    end

    describe "#dispatch" do
      let(:adapter) { class_double(Aethor::Pipeline::Runtime::Adapter, execute: :result) }

      it "returns the adapter result" do
        expect(request.dispatch(adapter)).to eq(:result)
      end

      it "delegates the request to the adapter class" do
        request.dispatch(adapter)
        expect(adapter).to have_received(:execute).with(request)
      end
    end
  end

  describe Aethor::Pipeline::Runtime::StatusRequest do
    it "defaults service to nil and lists all services" do
      expect(described_class.new(artifact_path: "/x/a.yml").status_cli_args).to eq(%w[-f /x/a.yml ps])
    end

    it "appends the service" do
      expect(described_class.new(artifact_path: "/x/a.yml", service: "web").status_cli_args)
        .to eq(%w[-f /x/a.yml ps web])
    end

    it "asks compose for JSON before the service" do
      expect(described_class.new(artifact_path: "/x/a.yml", service: "web", output: :json).status_cli_args)
        .to eq(%w[-f /x/a.yml ps --format json web])
    end
  end

  describe Aethor::Pipeline::Runtime::LogsRequest do
    it "defaults to snapshot mode without follow" do
      request = described_class.new(artifact_path: "/x/a.yml")
      expect(request).to have_attributes(mode: :snapshot, follow?: false, logs_cli_args: %w[-f /x/a.yml logs])
    end

    it "adds --follow and the service in follow mode" do
      request = described_class.new(artifact_path: "/x/a.yml", service: "web", mode: :follow)
      expect(request).to have_attributes(follow?: true, logs_cli_args: %w[-f /x/a.yml logs --follow web])
    end
  end

  describe Aethor::Pipeline::Runtime::ExecRequest do
    def build(**opts)
      described_class.new(artifact_path: "/x/a.yml", service: "web", command: %w[ls -l], **opts)
    end

    it "defaults to capture mode, runner :call and -T" do
      expect(build).to have_attributes(
        mode: :capture,
        runner_method: :call,
        exec_cli_args: %w[-f /x/a.yml exec -T web ls -l],
      )
    end

    it "streams with -T in stream mode" do
      expect(build(mode: :stream)).to have_attributes(
        runner_method: :stream,
        exec_cli_args: %w[-f /x/a.yml exec -T web ls -l],
      )
    end

    it "streams without -T in tty mode" do
      expect(build(mode: :tty)).to have_attributes(
        runner_method: :stream,
        exec_cli_args: %w[-f /x/a.yml exec web ls -l],
      )
    end

    it "does not wait for the service by default" do
      expect(build.ready_cli_args).to be_empty
    end

    it "waits for the service to be healthy without building or recreating it" do
      expect(build(wait: :healthy).ready_cli_args)
        .to eq(%w[-f /x/a.yml up -d --no-build --no-recreate --wait --wait-timeout 180 web])
    end
  end
end
