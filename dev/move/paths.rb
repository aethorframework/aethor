# frozen_string_literal: true

require "pathname"

module Dev
  class Move
    # Path arithmetic for require lines.
    module Paths
      class << self
        # The file a `require_relative` points at.
        #
        # @param origin [String] the requiring file, relative to the root
        # @param path [String] the string written in the require
        # @return [String] the target `.rb` file, relative to the root
        def resolve(origin, path)
          base = File.join(File.dirname(origin), path)
          Pathname.new(base.end_with?(".rb") ? base : "#{base}.rb").cleanpath.to_s
        end

        # The constant a file under lib/ is expected to declare.
        #
        # @param relative [String] e.g. "lib/aethor/pipeline/lock/writer.rb"
        # @return [String] e.g. "Aethor::Pipeline::Lock::Writer"
        def constant(relative)
          parts = relative.delete_prefix("lib/").delete_suffix(".rb").split("/")
          parts.map { |part| part.split("_").map(&:capitalize).join }.join("::")
        end

        # The string to write in a `require_relative` so that +from_file+ reaches +target+.
        #
        # The path is computed to the `.rb` file, so a file next to the directory of the same name
        # (`presenters/guidance.rb` from `presenters/guidance/stack.rb`) is `../guidance`, not `.`.
        #
        # @param from_file [String] the requiring file, relative to the root
        # @param target [String] the required `.rb` file, relative to the root
        # @return [String]
        def relative(from_file, target)
          Pathname
            .new(target)
            .relative_path_from(Pathname.new(File.dirname(from_file)))
            .to_s
            .delete_suffix(".rb")
        end
      end
    end
  end
end
