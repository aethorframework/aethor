# frozen_string_literal: true

require "aethor/boot/entry"

RSpec.describe Aethor::Boot::Entry do
  it "prints only the version for --version" do
    expect { described_class.start(%w[--version]) }.to output("#{Aethor::VERSION}\n").to_stdout
  end

  it "prints only the version for -v alone" do
    expect { described_class.start(%w[-v]) }.to output("#{Aethor::VERSION}\n").to_stdout
  end

  it "prints only the version for --version with the verbose flag" do
    expect { described_class.start(%w[-v --version]) }.to output("#{Aethor::VERSION}\n").to_stdout
  end

  it "keeps -v as --verbose after a command" do
    allow(Aethor::CLI).to receive(:start)
    described_class.start(%w[status -v])
    expect(Aethor::CLI).to have_received(:start).with(%w[status -v], {})
  end

  context "when a verb raises an error nothing handled" do
    before do
      allow(Aethor::CLI).to receive(:start).and_raise(NameError, "uninitialized constant NullManifest")
    end

    it "reports it in one line with how to see more" do
      expect { described_class.start(%w[init]) }.to raise_error(
        Thor::Error,
        "aethor init stopped: uninitialized constant NullManifest\nRun it again with -v for the details.",
      )
    end

    it "adds the class and the backtrace with -v" do
      expect { described_class.start(%w[init -v]) }.to raise_error(Thor::Error, /stopped: .*\nNameError\n  /)
    end
  end

  it "leaves a Thor error as it is" do
    allow(Aethor::CLI).to receive(:start).and_raise(Thor::Error, "Could not find command")
    expect { described_class.start(%w[nope]) }.to raise_error(Thor::Error, "Could not find command")
  end

  it "has no version command" do
    expect { described_class.start(%w[version]) }
      .to raise_error(SystemExit).and output(/Could not find command "version"/).to_stderr
  end
end
