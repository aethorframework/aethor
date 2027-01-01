# frozen_string_literal: true

require "fileutils"

# Writes the files a render is made from, for the specs of what it records.
module RenderFiles
  module_function

  # @param path [String]
  # @param text [String]
  # @return [void] the file, and the directories it needs
  def write(path, text)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
  end
end
