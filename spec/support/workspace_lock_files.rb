# frozen_string_literal: true

require "fileutils"
require "json"

# The lock files of a workspace, as the specs of {Aethor::Pipeline::Runtime::WorkspaceLock} see them from outside.
module WorkspaceLockFiles
  # The process that stands for another one in a record: the parent process, which is alive.
  OTHER_PROCESS = Process.ppid

  module_function

  # @param root [String] a workspace's product root
  # @return [String] where its lock files are
  def directory(root) = File.join(root, ".aethor", "state", "locks")

  # Holds a lock from an open file of its own, as another process would (a lock belongs to the open file, so this
  # process's own hold is refused), with a record of who holds it, while the block runs.
  #
  # @param directory [String] where the lock files are
  # @param claim [Aethor::Pipeline::Runtime::WorkspaceLock::Claim]
  # @yield
  def held_elsewhere(directory, claim, command: "aethor down cart", &)
    FileUtils.mkdir_p(directory)
    File.open(File.join(directory, claim.file), File::RDWR | File::CREAT) do |file|
      claim => { mode: }
      file.flock(Aethor::Pipeline::Runtime::WorkspaceLock::MODES.fetch(mode))
      recorded(file.path, { pid: OTHER_PROCESS, command:, mode: }, &)
    end
  end

  # @param directory [String] where the lock files are
  # @param claim [Aethor::Pipeline::Runtime::WorkspaceLock::Claim]
  # @return [Boolean] whether someone holds it
  def locked?(directory, claim)
    path = File.join(directory, claim.file)
    File.exist?(path) && File.open(path) { |file| file.flock(File::LOCK_EX | File::LOCK_NB) } == false
  end

  # Runs the block with the record of a holder next to the lock file, and deletes it after.
  def recorded(path, fields)
    records = "#{path}.holders"
    FileUtils.mkdir_p(records)
    File.write(File.join(records, OTHER_PROCESS.to_s), JSON.generate(fields))
    yield
  ensure
    FileUtils.rm_rf(records)
  end
end
