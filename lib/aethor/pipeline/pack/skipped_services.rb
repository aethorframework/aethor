# frozen_string_literal: true

require "yaml"

require_relative "errors"
require_relative "local_source"

module Aethor
  module Pipeline
    module Pack
      # The services this machine leaves out: those of +.aethor/state/skip+ and those the selected variant turns off
      # (+services.skip+ of the local configuration, {LocalSource}).
      #
      # A skipped service stays in +workspace.yml+, which every machine shares, but it is not cloned, rendered,
      # initialized or checked here.
      module SkippedServices
        module_function

        # @param product_root [String]
        # @return [Array<String>] the names in +services.skip+; none when the configuration cannot be built (the
        #   configuration parser reports why)
        def names(product_root)
          raw = LocalSource.raw(product_root)
          list = raw.is_a?(Hash) ? raw.dig(:services, :skip) : nil
          Array(list).map(&:to_s)
        rescue Psych::Exception, SystemCallError, ValidationError
          []
        end
      end
    end
  end
end
