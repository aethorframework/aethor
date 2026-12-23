# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Root::Help do
  def run(*args)
    described_class.call(Thor::Shell::Basic.new, *args)
  end

  it "prints the catalog with usage and the command groups for bare help" do
    expect { run }.to output(/Usage:.*doctor/m).to_stdout
  end

  it "lists the help command with its stable description" do
    expect { run }.to output(/help\s+#{Regexp.escape(described_class.description)}/).to_stdout
  end

  it "prints the detail of one root verb" do
    expect { run("doctor") }.to output(/aethor doctor/).to_stdout
  end

  it "prints the detail of a verb of another group" do
    expect { run("up") }.to output(/aethor up/).to_stdout
  end

  it "fails for an unknown verb path" do
    expect { run("local nonexistent") }.to raise_error(Thor::Error, /local nonexistent/)
  end

  describe ".render" do
    def catalog(columns)
      shell = RecordingShell.new
      terminal = AethorKit::Logo::Terminal.new(art: true, truecolor: false, columns:, cell_ratio: 2.0)
      described_class.render(shell, terminal)
      shell.output.gsub(/\e\[[0-9;]*m/, "")
    end

    it "writes the wordmark and the version in one line, then the usage beside the logo" do
      version = Regexp.escape(Aethor::VERSION)
      expect(catalog(100)).to match(/A E T H O R · #{version}\n.*\n.*   Usage: aethor COMMAND \[OPTIONS\]\n/i)
    end

    it "writes the pointer to the site on the last row of the logo" do
      expect(catalog(100)).to match(%r{   More at https://aethorframework\.org/\n})
    end

    it "writes the global options beside the logo and not again after the commands" do
      expect(catalog(100).scan("-w, --workspace PATH").size).to eq(1)
    end

    it "ends with the commands when the options are beside the logo" do
      expect(catalog(100).rstrip).to end_with(described_class.description_for("implode"))
    end

    it "writes the usage first and the options last when they do not fit beside the logo" do
      expect(catalog(50)).to match(/\A(?:.*\n)*?Usage: aethor COMMAND \[OPTIONS\]\n(?:.*\n)*Options:\n/)
    end

    it "no longer writes the tagline" do
      expect(catalog(100)).not_to include("Aethor Community Edition.")
    end
  end
end
