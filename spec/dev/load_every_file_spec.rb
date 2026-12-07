# frozen_string_literal: true

require "fileutils"
require "open3"
require "rbconfig"
require "tmpdir"
require_relative "../../dev/load_every_file"

# Every Ruby file of lib/ must load on its own. The suite loads the whole gem first, so a file that
# forgot a require, or that points at a path a move changed, still passes there.
RSpec.describe Dev::LoadEveryFile do
  describe "the gem", :slow do
    let(:output) do
      Open3.capture2e(RbConfig.ruby, "-Ilib", "-Ivendor", "dev/load_every_file.rb", chdir: REPO_ROOT).first
    end

    it "loads each file of lib/ in a clean process" do
      expect(output).to eq("")
    end
  end

  describe "a directory with a broken file" do
    let(:lib) { Dir.mktmpdir("aethor-load-every-file-") }
    let(:failures) { described_class.new(["pack"], jobs: 2, lib:).failures }

    before do
      FileUtils.mkdir_p(File.join(lib, "pack"))
      File.write(File.join(lib, "pack", "good.rb"), "# frozen_string_literal: true\n\nGOOD_FILE = 1\n")
      File.write(File.join(lib, "pack", "bad.rb"), "# frozen_string_literal: true\n\nrequire_relative \"missing\"\n")
    end

    after do
      FileUtils.remove_entry(lib)
    end

    it "reports only the file that fails" do
      expect(failures.map { |line| line.split(":").first }).to eq(["pack/bad.rb"])
    end
  end
end
