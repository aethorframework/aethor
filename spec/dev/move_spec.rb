# frozen_string_literal: true

require "fileutils"
require "open3"
require "tmpdir"
require "yaml"
require_relative "../../dev/move"

# Runs the mover on a small repository with the same layout as aethor: lib, mirrored specs and locales.
RSpec.describe Dev::Move, :slow do
  let(:root) { Dir.mktmpdir("aethor-move-") }

  def write(path, content)
    target = File.join(root, path)
    FileUtils.mkdir_p(File.dirname(target))
    File.write(target, content)
  end

  def read(path)
    File.read(File.join(root, path))
  end

  def git(*args)
    Open3.capture2e("git", *args, chdir: root)
  end

  def request(from, to, constants = {})
    described_class::Request.new(from:, to:, root:, constants:)
  end

  def move(from, to, constants = {})
    described_class.call(request(from, to, constants))
  end

  before do
    git("init", "-q")
    git("config", "user.email", "spec@example.test")
    git("config", "user.name", "Spec")
    git("config", "commit.gpgsign", "false")
    write("lib/aethor/pack/loader.rb", <<~RUBY)
      # frozen_string_literal: true

      require_relative "errors"
      require_relative "../support/runner"

      module Aethor
        module Pack
          class Loader
            SCOPE = "pack.loader"
          end
        end
      end
    RUBY
    write(
      "lib/aethor/pack/errors.rb",
      "module Aethor\n  module Pack\n    class Errors\n    end\n  end\nend\n",
    )
    write(
      "lib/aethor/support/runner.rb",
      "module Aethor\n  module Support\n    class Runner\n    end\n  end\nend\n",
    )
    write(
      "lib/aethor/cli/command.rb",
      "require_relative \"../pack/loader\"\nrequire \"aethor/pack/errors\"\n",
    )
    write(
      "spec/aethor/pack/loader_spec.rb",
      "require \"aethor/pack/loader\"\nRSpec.describe Aethor::Pack::Loader do\nend\n",
    )
    write(
      "config/locales/pack/loader/en.yml",
      "en:\n  pack:\n    loader:\n      title: \"Loader\"\n      body: |-\n        Text\n",
    )
    git("add", ".")
    git("commit", "-q", "-m", "fixture")
  end

  after do
    FileUtils.remove_entry(root)
  end

  describe "moving a file" do
    before do
      move("pack/loader.rb", "pipeline/pack/loader.rb")
    end

    it "moves the file" do
      expect(File).to exist(File.join(root, "lib/aethor/pipeline/pack/loader.rb"))
    end

    it "moves the mirrored spec" do
      expect(File).to exist(File.join(root, "spec/aethor/pipeline/pack/loader_spec.rb"))
    end

    it "points its relative requires at the files that did not move" do
      expect(read("lib/aethor/pipeline/pack/loader.rb")).to include('require_relative "../../support/runner"')
    end

    it "points its relative requires at the files it was next to" do
      expect(read("lib/aethor/pipeline/pack/loader.rb")).to include('require_relative "../../pack/errors"')
    end

    it "points other files at the new place" do
      expect(read("lib/aethor/cli/command.rb")).to include('require_relative "../pipeline/pack/loader"')
    end

    it "rewrites absolute requires of the moved file only" do
      expect(read("spec/aethor/pipeline/pack/loader_spec.rb")).to include('require "aethor/pipeline/pack/loader"')
    end

    it "renames the dotted scope of the moved path" do
      expect(read("lib/aethor/pipeline/pack/loader.rb")).to include('SCOPE = "pipeline.pack.loader"')
    end

    it "re-nests the keys of the locale file" do
      expect(read("config/locales/pipeline/pack/loader/en.yml"))
        .to start_with("en:\n  pipeline:\n    pack:\n      loader:\n        title:")
    end

    it "keeps the block scalars of the locale file" do
      expect(read("config/locales/pipeline/pack/loader/en.yml")).to end_with("        body: |-\n          Text\n")
    end

    it "leaves the old directories out" do
      expect(File).not_to exist(File.join(root, "config/locales/pack/loader"))
    end

    it "removes the parents the move left empty" do
      expect(File).not_to exist(File.join(root, "config/locales/pack"))
    end

    it "records the declared constants for an extension gem to follow" do
      moves = YAML.safe_load_file(File.join(root, Dev::Move::Handoff::PATH)).fetch("moves")
      expect(moves.first).to include("constants" => %w[Aethor Aethor::Pack Aethor::Pack::Loader])
    end
  end

  describe "moving a directory" do
    before do
      move("pack", "pipeline/pack")
    end

    it "moves every file under it" do
      expect(Dir.glob("lib/aethor/pipeline/pack/*.rb", base: root))
        .to contain_exactly("lib/aethor/pipeline/pack/errors.rb", "lib/aethor/pipeline/pack/loader.rb")
    end

    it "keeps the requires between the files that moved together" do
      expect(read("lib/aethor/pipeline/pack/loader.rb")).to include('require_relative "errors"')
    end
  end

  describe "renaming a constant" do
    before do
      move("pack/loader.rb", "pipeline/pack/loader.rb", { "Aethor::Pack" => "Aethor::Pipeline::Pack" })
    end

    it "renames it where it is written in full" do
      expect(read("spec/aethor/pipeline/pack/loader_spec.rb")).to include("Aethor::Pipeline::Pack::Loader")
    end

    it "records the rename" do
      renames = YAML.safe_load_file(File.join(root, Dev::Move::Handoff::PATH)).fetch("renames")
      expect(renames).to eq("Aethor::Pack" => "Aethor::Pipeline::Pack", "Pack::Loader" => "Pipeline::Pack::Loader")
    end
  end

  describe "the nesting of a moved file" do
    let(:moved) { read("lib/aethor/pipeline/pack/loader.rb") }

    before do
      move("pack/loader.rb", "pipeline/pack/loader.rb")
    end

    it "spells the new path" do
      expect(moved).to include("module Aethor\n  module Pipeline\n    module Pack\n      class Loader\n")
    end

    it "re-indents the body and the closing ends" do
      expect(moved).to end_with("        SCOPE = \"pipeline.pack.loader\"\n      end\n    end\n  end\nend\n")
    end

    it "renames references to the constant elsewhere" do
      expect(read("spec/aethor/pipeline/pack/loader_spec.rb")).to include("Aethor::Pipeline::Pack::Loader")
    end
  end

  describe "a reference written relative to a namespace" do
    before do
      write(
        "lib/aethor/pack/deep/thing.rb",
        "module Aethor\n  module Pack\n    module Deep\n      class Thing\n      end\n    end\n  end\nend\n",
      )
      write(
        "lib/aethor/pack/user.rb",
        "module Aethor\n  module Pack\n    X = Deep::Thing\n  end\nend\n",
      )
      git("add", ".")
      git("commit", "-q", "-m", "relative")
    end

    it "is reported, because a text rename cannot resolve it" do
      expect(move("pack/deep/thing.rb", "pipeline/thing.rb").warnings)
        .to include("relative reference, check it: lib/aethor/pack/user.rb:3")
    end
  end

  describe "a moved file whose nesting is not the usual chain" do
    it "is left alone and reported" do
      write("lib/aethor/pack/odd.rb", "module Aethor::Pack\n  class Odd\n  end\nend\n")
      git("add", ".")
      git("commit", "-q", "-m", "odd")
      expect(move("pack/odd.rb", "pipeline/odd.rb").warnings)
        .to include("nesting not rewritten, edit by hand: lib/aethor/pipeline/odd.rb")
    end
  end

  describe "a constant that is written with a leading ::" do
    it "is renamed too" do
      write("lib/aethor/cli/other.rb", "X = ::Aethor::Pack::Loader\n")
      git("add", ".")
      git("commit", "-q", "-m", "other")
      move("pack/loader.rb", "pipeline/pack/loader.rb", { "Aethor::Pack" => "Aethor::Pipeline::Pack" })
      expect(read("lib/aethor/cli/other.rb")).to eq("X = ::Aethor::Pipeline::Pack::Loader\n")
    end
  end

  describe "a dry run" do
    it "changes nothing" do
      described_class.plan(request("pack/loader.rb", "pipeline/pack/loader.rb"))
      expect(File).to exist(File.join(root, "lib/aethor/pack/loader.rb"))
    end

    it "lists the files that would move" do
      result = described_class.plan(request("pack/loader.rb", "pipeline/pack/loader.rb"))
      expect(result.entries.map(&:to)).to include("lib/aethor/pipeline/pack/loader.rb")
    end
  end

  describe "when it cannot start" do
    it "accepts the renames an earlier move staged" do
      move("pack/errors.rb", "pack/failures.rb")
      expect { move("pack/loader.rb", "pipeline/pack/loader.rb") }.not_to raise_error
    end

    it "refuses while something is staged" do
      write("lib/aethor/extra.rb", "")
      git("add", "lib/aethor/extra.rb")
      expect { move("pack/loader.rb", "pipeline/pack/loader.rb") }.to raise_error(described_class::Error, /staged/)
    end

    it "refuses a missing source" do
      expect { move("pack/missing.rb", "pipeline/missing.rb") }
        .to raise_error(described_class::Error, /does not exist/)
    end

    it "refuses an existing destination" do
      expect { move("pack/loader.rb", "pack/errors.rb") }.to raise_error(described_class::Error, /already exists/)
    end
  end

  describe "a file that builds a path from __dir__" do
    it "warns that the path may no longer resolve" do
      write("lib/aethor/pack/paths.rb", "ROOT = File.expand_path(\"../..\", __dir__)\n")
      git("add", ".")
      git("commit", "-q", "-m", "paths")
      result = move("pack/paths.rb", "pipeline/pack/paths.rb")
      expect(result.warnings).to include(a_string_including("pipeline/pack/paths.rb"))
    end
  end
end
