# frozen_string_literal: true

# A lock stand-in for image checks: only +modules+ (name => entry with +image+) is read.
module LockedImages
  # One pinned module: only its image is read.
  Entry = Struct.new(:image)
  # The lock: only its modules are read.
  Lock = Struct.new(:modules)

  class << self
    # @param images [Array<String>] one module per image, named +module0+, +module1+, ...
    # @return [Lock]
    def lock(images)
      Lock.new(images.each_with_index.to_h { |image, index| ["module#{index}", Entry.new(image)] })
    end
  end
end

# Builds ProcessRunner capture results for specs that double the runner.
module CaptureResults
  class << self
    # @param success [Boolean]
    # @param stdout [String]
    # @param stderr [String]
    # @return [Aethor::Support::ProcessRunner::CaptureResult]
    def build(success, stdout: "", stderr: "")
      Aethor::Support::ProcessRunner::CaptureResult.new(success:, stdout:, stderr:)
    end
  end
end
