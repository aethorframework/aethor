# frozen_string_literal: true

require "fileutils"

require_relative "paths"

module Aethor
  module Pipeline
    module Pack
      # The file that holds the name of the profile this machine selected: +.aethor/state/profile+. It is read
      # before the pack is loaded (the active variant shapes the local configuration), so it depends on nothing
      # but the paths; {ActiveProfile} checks a name against the configuration.
      module ProfileSelection
        module_function

        # @param product_root [String]
        # @return [String, nil] the stored name; nil when there is none or it is blank
        def read(product_root)
          path = Paths.active_profile_path(product_root)
          return unless File.file?(path)

          name = File.read(path).strip
          name unless name.empty?
        end

        # @param product_root [String]
        # @param name [String]
        # @return [void]
        def write(product_root, name)
          path = Paths.active_profile_path(product_root)
          FileUtils.mkdir_p(File.dirname(path))
          File.write(path, "#{name}\n")
        end
      end
    end
  end
end
