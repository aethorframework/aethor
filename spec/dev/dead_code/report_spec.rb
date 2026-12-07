# frozen_string_literal: true

require "fileutils"
require "json"
require "tmpdir"
require_relative "../../../dev/dead_code/report"

# Each scan of the dead code report, on a small checkout with the same layout as aethor.
RSpec.describe Dev::DeadCode::Report do
  let(:root) { Dir.mktmpdir("aethor-dead-code-") }

  def write(path, content)
    target = File.join(root, path)
    FileUtils.mkdir_p(File.dirname(target))
    File.write(target, content)
  end

  # A SimpleCov resultset: run name => { file => hits per line }.
  def coverage(runs)
    write(Dev::DeadCode::CoverageData::RESULTSET, JSON.dump(runs.transform_values { |files| run(files) }))
  end

  def run(files)
    { "coverage" => files.to_h { |file, lines| [File.join(root, file), { "lines" => lines }] } }
  end

  def evidence
    suite, commands = Dev::DeadCode::CoverageData.load(root)
    Dev::DeadCode::Evidence.new(suite:, commands:)
  end

  after do
    FileUtils.remove_entry(root)
  end

  describe Dev::DeadCode::Evidence do
    before do
      coverage(
        "rspec" => { "lib/a.rb" => [1, 1, 0, 1] },
        "verb:doctor" => { "lib/a.rb" => [1, 0, 0, 0] },
      )
    end

    it "says nothing when a command ran the code" do
      expect(evidence.for("lib/a.rb", 1..1)).to be_nil
    end

    it "flags code only the suite ran" do
      expect(evidence.for("lib/a.rb", 2..2)).to eq("only the suite ran it")
    end

    it "flags code nothing ran" do
      expect(evidence.for("lib/a.rb", 3..3)).to eq("never ran")
    end

    it "flags a file nothing loaded" do
      expect(evidence.for("lib/b.rb")).to eq("never loaded")
    end
  end

  describe Dev::DeadCode::Methods do
    let(:missing) { { "A" => [%w[called lib/a.rb:1-3], %w[dead lib/a.rb:5-7]] } }

    before do
      coverage(
        "rspec" => { "lib/a.rb" => [1, 1, 1, nil, 1, 0, nil] },
        "verb:help" => { "lib/a.rb" => [1, 0, 0, nil, 1, 0, nil] },
      )
    end

    it "ignores the def line, which runs when the file loads" do
      keys = described_class.new(missing, evidence).candidates.map(&:key)
      expect(keys).to eq(["A#called", "A#dead"])
    end

    it "explains why a method looks dead" do
      dead = described_class.new(missing, evidence).candidates.last
      expect(dead.evidence).to eq("no call in lib/, never ran")
    end
  end

  describe ".debride" do
    let(:lockfile) { File.join(REPO_ROOT, "Gemfile.lock") }

    it "leaves the main lockfile as it was" do
      before = File.read(lockfile)
      Dev::DeadCode::Methods.debride(REPO_ROOT)
      expect(File.read(lockfile)).to eq(before)
    end
  end

  describe Dev::DeadCode::LocaleKeys do
    subject(:keys) { described_class.new(root).candidates.map(&:key) }

    before do
      write("config/locales/app/x/en.yml", <<~YAML)
        en:
          app:
            x:
              used: "a"
              shared: "b"
              reason_resolution: "c"
              service_started: "d"
              plural:
                one: "e"
                other: "f"
              gone: "g"
      YAML
      write("lib/x.rb", <<~RUBY)
        SCOPE = "app.x"
        translate(:used)
        I18n.t("\#{SCOPE}.plural", count: 1)
        I18n.t("\#{SCOPE}.\#{reason}_resolution")
        translate(:"service_\#{key}")
      RUBY
      write("lib/concern.rb", "translate(:shared)\nREASONS = %i[reason].freeze\nKEYS = [:started].freeze\n")
    end

    it "reports only the key no code names" do
      expect(keys).to eq(["app.x.gone"])
    end
  end

  describe Dev::DeadCode::Constants do
    before do
      write("lib/a.rb", "class Used\nend\nclass Unused\nend\nHelper = Data.define(:x)\nHelper.new(x: 1)\n")
      write("lib/b.rb", "Used.new\n")
    end

    it "reports a constant named only where it is defined" do
      expect(described_class.new(root).candidates.map(&:key)).to eq(["Unused"])
    end
  end

  describe Dev::DeadCode::Assets do
    before do
      write("modules/redis/module.yml", "assets:\n  compose: compose/redis.compose.yml\n")
      write("compose/redis.compose.yml", "services: {}\n")
      write("compose/orphan.compose.yml", "services: {}\n")
      write("lib/aethor/adapters/capabilities/cache/redis.rb", "def module_name = \"redis\"\n")
      write("modules/gone/module.yml", "assets: {}\n")
      write("aethor-0.1.0.gem", "")
    end

    it "reports a fragment no module lists, a module no adapter names, and a stray gem" do
      expect(described_class.new(root).candidates.map(&:key))
        .to eq(%w[compose/orphan.compose.yml modules/gone/module.yml aethor-0.1.0.gem])
    end
  end

  describe Dev::DeadCode::Keep do
    let(:candidates) do
      [
        Dev::DeadCode::Candidate.new(kind: :method, key: "A::Commands::Up#up", location: "x", evidence: "y"),
        Dev::DeadCode::Candidate.new(kind: :method, key: "A::B#dead", location: "x", evidence: "y"),
      ]
    end

    let(:keep) do
      described_class.new(
        [
          described_class::Entry.new(kind: "method", pattern: "A::Commands::*#*", reason: "Thor"),
          described_class::Entry.new(kind: "constant", pattern: "Gone", reason: "removed since"),
        ]
      )
    end

    it "leaves the candidates no entry covers" do
      expect(keep.partition(candidates).first.map(&:key)).to eq(["A::B#dead"])
    end

    it "lists the entries that covered nothing" do
      expect(keep.partition(candidates).last.map(&:pattern)).to eq(["Gone"])
    end
  end

  describe "the report" do
    it "writes one section per kind with candidates" do
      candidate = Dev::DeadCode::Candidate.new(kind: :constant, key: "Unused", location: "lib/a.rb:3", evidence: "e")
      text = File.read(described_class.new(root:).write([candidate], []))
      expect(text).to include("## Constants named nowhere in lib/ (1)\n\n- `Unused` (lib/a.rb:3): e")
    end
  end
end
