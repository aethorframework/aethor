# frozen_string_literal: true

require "aethor/cli/namespace"

module Aethor
  module Cli
    module Commands
      class NestingGroup
        # Namespace inside a group, which the loader refuses.
        class Nested < Namespace
          class << self
            def namespace_description
              "nested"
            end
          end
        end
      end
    end
  end
end
