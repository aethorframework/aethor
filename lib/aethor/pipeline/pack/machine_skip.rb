# frozen_string_literal: true

require "fileutils"

require_relative "paths"

module Aethor
  module Pipeline
    module Pack
      # The services this machine leaves out: +.aethor/state/skip+, one name per line, beside the selected
      # profile and, like it, not shared. A skipped service stays in +workspace.yml+ but is not cloned, rendered,
      # initialized or checked here ({SkippedServices}).
      module MachineSkip
        module_function

        # @param product_root [String]
        # @return [Array<String>]
        def read(product_root)
          path = Paths.skip_path(product_root)
          return [] unless File.file?(path)

          File.readlines(path, chomp: true).map(&:strip).reject(&:empty?)
        end

        # @param product_root [String]
        # @param names [Array<String>] added to those already there
        # @return [Array<String>] every skipped name
        def add(product_root, names)
          all = read(product_root) | names.map(&:to_s)
          write(Paths.skip_path(product_root), all)
          all
        end

        # @param path [String]
        # @param names [Array<String>]
        # @return [void]
        def write(path, names)
          FileUtils.mkdir_p(File.dirname(path))
          File.write(path, names.map { |name| "#{name}\n" }.join)
        end
        private_class_method :write
      end
    end
  end
end
