# frozen_string_literal: true

require "rbconfig"
require "tmpdir"
require "aethor/support/process_runner"

# Runs real child processes (the running Ruby) so the calls into Open3 and Kernel are exercised.
RSpec.describe Aethor::Support::ProcessRunner do
  let(:ruby) { RbConfig.ruby }

  describe ".capture" do
    it "returns the standard output" do
      expect(described_class.capture(ruby, "-e", "print :out").stdout).to eq("out")
    end

    it "returns the standard error" do
      expect(described_class.capture(ruby, "-e", "warn :err").stderr).to eq("err\n")
    end

    it "reports success" do
      expect(described_class.capture(ruby, "-e", "exit 0").success).to be(true)
    end

    it "reports failure" do
      expect(described_class.capture(ruby, "-e", "exit 3").success).to be(false)
    end

    it "runs in the given directory" do
      Dir.mktmpdir("process-runner-") do |dir|
        expect(described_class.capture(ruby, "-e", "print Dir.pwd", chdir: dir).stdout).to eq(File.realpath(dir))
      end
    end

    it "passes the given environment" do
      expect(described_class.capture(ruby, "-e", "print ENV['PR_SPEC']", env: { PR_SPEC: "1" }).stdout).to eq("1")
    end
  end

  describe ".capture with a timeout" do
    it "returns the output of a command that finishes in time" do
      expect(described_class.capture(ruby, "-e", "print :out", timeout: 10).stdout).to eq("out")
    end

    it "reports the exit status of a command that finishes in time" do
      expect(described_class.capture(ruby, "-e", "exit 2", timeout: 10).success).to be(false)
    end

    it "gives up on a command that runs too long" do
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      described_class.capture(ruby, "-e", "sleep 30", timeout: 0.5)
      expect(Process.clock_gettime(Process::CLOCK_MONOTONIC) - started).to be < 5
    end

    it "marks a command that ran too long as timed out" do
      result = described_class.capture(ruby, "-e", "sleep 30", timeout: 0.5)
      expect([result.success, result.stderr]).to eq([false, "timed out"])
    end

    it "keeps output written before the timeout" do
      result = described_class.capture(ruby, "-e", "$stdout.sync = true; print :early; sleep 30", timeout: 1)
      expect(result.stdout).to eq("early")
    end
  end

  describe ".call" do
    it "is true when the command succeeds" do
      expect(described_class.call(ruby, "-e", "exit 0")).to be(true)
    end

    it "is false when the command fails" do
      expect(described_class.call(ruby, "-e", "exit 1")).to be(false)
    end
  end
end
