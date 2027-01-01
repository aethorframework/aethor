# frozen_string_literal: true

require "fileutils"
require "json"

# The lock file of a workspace, as the specs of {Aethor::Pipeline::Runtime::WorkspaceLock} see it from outside.
module WorkspaceLockFiles
  module_function

  # Holds the lock from an open file of its own, as another process would, while the block runs.
  #
  # @param path [String] the lock file
  # @yield
  def held_elsewhere(path, pid: 4242, command: "aethor down cart")
    FileUtils.mkdir_p(File.dirname(path))
    File.open(path, File::RDWR | File::CREAT) do |file|
      file.flock(File::LOCK_EX)
      file.write(JSON.generate(pid:, command:)) && file.flush
      yield
    end
  end

  # @param path [String] the lock file
  # @return [Boolean] whether someone holds it
  def locked?(path)
    File.exist?(path) && File.open(path) { |file| file.flock(File::LOCK_EX | File::LOCK_NB) } == false
  end
end
