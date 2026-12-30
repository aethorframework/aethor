# frozen_string_literal: true

require "fileutils"
require "tmpdir"

# The gem the acceptance specs build from the Community checkout, built once per run of the suite: a build takes
# seconds and every example that reads it would otherwise build its own. What the build did to the checkout is taken
# around that one build, so an example can still check that it left the checkout as it was.
class BuiltGem
  # One build: the gem, the directory it was built in, and the state of the checkout before and after it.
  Result = Data.define(:path, :build_dir, :checkout_before, :checkout_after)

  # The builds of this run, by builder. The suite runs in one thread, so it is filled once and read after.
  RUNS = Hash.new.compare_by_identity

  class << self
    # @param builder [#build_gem!]
    # @param checkout_state [#call]
    # @return [BuiltGem] the one build of the run for this builder
    def for(builder, checkout_state:)
      RUNS[builder] ||= new(builder:, checkout_state:)
    end
  end

  # @param builder [#build_gem!] what builds the gem from a stage directory into a build directory
  # @param checkout_state [#call] the state of the Community checkout, as the examples compare it
  def initialize(builder:, checkout_state:)
    @builder = builder
    @checkout_state = checkout_state
  end

  # @return [Result] the build, done on the first call
  def result
    @result ||= build
  end

  private

  # @return [Result]
  def build
    stage, build_dir = Scratch.directories
    before = checkout
    path = @builder.build_gem!(stage, build_dir)
    Result.new(path:, build_dir:, checkout_before: before, checkout_after: checkout)
  end

  # @return [Object] the state of the checkout now
  def checkout = @checkout_state.call

  # Directories that last the run of the suite.
  module Scratch
    module_function

    # @return [Array(String, String)] an empty stage and build directory, removed when the run ends
    def directories
      root = directory
      %w[stage build].map { |name| subdirectory(root, name) }
    end

    # @return [String] a new directory, removed when the run ends
    def directory
      Dir.mktmpdir("aethor-built-gem-").tap { |path| at_exit { remove(path) } }
    end

    # @param root [String]
    # @param name [String]
    # @return [String] +root/name+, created
    def subdirectory(root, name)
      File.join(root, name).tap { |path| FileUtils.mkdir_p(path) }
    end

    # @param path [String]
    def remove(path)
      FileUtils.remove_entry(path) if File.directory?(path)
    end
  end
end
