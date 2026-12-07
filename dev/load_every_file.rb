# frozen_string_literal: true

# Loads every Ruby file of lib/ on its own, each in a forked process, and prints the ones that fail.
#
# A file that works only because another one happened to load first (a missing `require_relative`),
# or that points at a path that no longer exists after a move, fails here and not in the suite.
#
# Usage: ruby -Ilib -Ivendor dev/load_every_file.rb [DIRECTORY...]
#   Without arguments it checks all of lib/aethor. Exit status 1 when a file fails.
#
# The parent boots only what every entry point boots (the extension registry and the locales).
# Each child then requires one file, so a file that forgets to require its own dependencies fails.
require "etc"

# Maintainer tools of the aethor checkout (`dev/`): not part of the gem.
module Dev
  # Forks one process per file under lib/, a batch at a time, and collects the failures.
  class LoadEveryFile
    LIB = File.expand_path("../lib", __dir__)

    # A forked process loading one file.
    Child = Data.define(:pid, :name, :reader) do
      # Waits for the process and reads what it reported.
      #
      # @return [String, nil] "name: error", or nil when the file loaded
      def failure
        Process.wait(pid)
        message = reader.read
        reader.close
        "#{name}: #{message}" unless message.empty?
      end
    end

    class << self
      # @param error [Exception]
      # @return [String] the first line of the error, with its class
      def describe(error)
        "#{error.class}: #{error.message.lines.first.to_s.strip}"
      end
    end

    # @param roots [Array<String>] directories under lib/ to check (default: all of lib/aethor)
    # @param jobs [Integer] processes running at once
    # @param lib [String] the load path root the files are required from
    def initialize(roots = ["aethor"], jobs: Etc.nprocessors, lib: LIB)
      @lib = lib
      @files = roots.flat_map { |root| Dir[File.join(lib, root, "**", "*.rb")] }.sort
      @jobs = jobs
    end

    # @return [Array<String>] one "path: error" line for each file that failed to load
    def failures
      boot
      @files.each_slice(@jobs).flat_map { |batch| run(batch) }.sort
    end

    private

    # Loaded here, not at the top of the file, so requiring this file does not freeze the registry.
    def boot
      return if defined?(Aethor::Extensions)

      require "aethor/extensions"
      require "aethor/support/i18n_boot"
      Aethor::Extensions.load!
      Aethor::Support::I18nBoot.configure!
    end

    def run(batch)
      batch.map { |file| start(file) }.filter_map(&:failure)
    end

    def start(file)
      reader, writer = IO.pipe
      pid = fork { child(file, reader, writer) }
      writer.close
      Child.new(pid:, name: file.delete_prefix("#{@lib}/"), reader:)
    end

    def child(file, reader, writer)
      reader.close
      exit!(load_status(file, writer))
    end

    def load_status(file, writer)
      load_quietly(file)
      0
    rescue ScriptError, StandardError => error
      writer.write(self.class.describe(error))
      1
    end

    def load_quietly(file)
      $VERBOSE = nil
      $LOAD_PATH.unshift(@lib)
      require file.delete_prefix("#{@lib}/").delete_suffix(".rb")
    end
  end
end

if $PROGRAM_NAME == __FILE__
  found = Dev::LoadEveryFile.new(ARGV.empty? ? ["aethor"] : ARGV).failures
  puts found
  exit(found.empty? ? 0 : 1)
end
