# frozen_string_literal: true

require "fileutils"

# Writes the host.yml aethor init writes on a new machine (the packaged choices of examples/host.yml) into a
# configuration directory, so an example runs on a host that makes every choice.
module HostFileSeed
  module_function

  # @param config_home [String] the example's XDG_CONFIG_HOME
  # @return [void]
  def call(config_home)
    directory = File.join(config_home, "aethor")
    FileUtils.mkdir_p(directory)
    FileUtils.cp(File.join(REPO_ROOT, "examples", "host.yml"), File.join(directory, "host.yml"))
  end
end
