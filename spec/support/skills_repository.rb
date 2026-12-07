# frozen_string_literal: true

require "fileutils"
require "open3"

# A local git repository with one commit, used as a skills source in specs.
class SkillsRepository
  GIT_ENV = {
    "GIT_AUTHOR_NAME" => "spec",
    "GIT_AUTHOR_EMAIL" => "spec@example.com",
    "GIT_COMMITTER_NAME" => "spec",
    "GIT_COMMITTER_EMAIL" => "spec@example.com",
    "GIT_CONFIG_GLOBAL" => File::NULL,
    "GIT_CONFIG_NOSYSTEM" => "1",
  }.freeze

  attr_reader :path

  # @param path [String]
  def initialize(path)
    @path = path
  end

  # @param file [String]
  # @param content [String]
  # @return [SkillsRepository]
  def commit(file, content)
    prepare
    File.write(File.join(path, file), content)
    git("add", file)
    git("commit", "--quiet", "-m", "add #{file}")
    self
  end

  private

  def prepare
    FileUtils.mkdir_p(path)
    git("init", "--quiet") unless File.directory?(File.join(path, ".git"))
  end

  def git(*args)
    _out, error, status = Open3.capture3(GIT_ENV, "git", *args, chdir: path)
    raise "git #{args.first} failed: #{error}" unless status.success?
  end
end
