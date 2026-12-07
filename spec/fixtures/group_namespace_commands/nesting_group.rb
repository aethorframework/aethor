# frozen_string_literal: true

require "aethor/cli/group"

module Aethor
  module Cli
    module Commands
      # Group that wrongly holds a namespace, used by the discovery spec.
      class NestingGroup < Group
        class << self
          def namespace_description
            "nesting group"
          end
        end
      end
    end
  end
end
