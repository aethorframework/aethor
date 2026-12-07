# frozen_string_literal: true

module Aethor
  module Pipeline
    module Graph
      # Constants for the platform graph model.
      module Schema
        NODE_KINDS = %i[
          capability
          module
          service
          network
          runtime
          resource
          secret
          credentials
        ].freeze

        EDGE_KINDS = %i[
          provides
          depends_on
          exposes
          limits
          routes
          hosts
          discovers
          secures
          scrapes
          visualizes
          collects
          exports
        ].freeze

        ID_PREFIXES = {
          capability: "capability",
          module: "module",
          service: "service",
          network: "network",
          runtime: "runtime",
          resource: "resource",
          secret: "secret",
          credentials: "credentials",
        }.freeze
      end
    end
  end
end
