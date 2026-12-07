# frozen_string_literal: true

require "aethor/cli/group"

module Aethor
  module Cli
    module Commands
      # Group used by the extension command discovery spec.
      class ExtensionGroup < Group
        class << self
          def namespace_description
            "fixture group"
          end

          def namespace_title
            "Fixture"
          end
        end
      end
    end
  end
end
