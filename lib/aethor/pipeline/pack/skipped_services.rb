# frozen_string_literal: true

require "yaml"

require_relative "paths"

module Aethor
  module Pipeline
    module Pack
      # The services this machine leaves out: +services.skip+ in +local.yml+.
      #
      # A skipped service stays in +workspace.yml+, which every machine shares, but it is not cloned, rendered,
      # initialized or checked here.
      module SkippedServices
        module_function

        # @param product_root [String]
        # @return [Array<String>] the names in +services.skip+; none when +local.yml+ is unreadable (the
        #   configuration parser reports that)
        def names(product_root)
          raw = YAML.safe_load_file(Paths.local_configuration_path(product_root))
          list = raw.is_a?(Hash) ? raw.dig("services", "skip") : nil
          Array(list).map(&:to_s)
        rescue Psych::Exception, SystemCallError
          []
        end
      end
    end
  end
end
