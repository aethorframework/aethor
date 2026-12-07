# frozen_string_literal: true

require "aethor/cli/namespace"

module Aethor
  module Cli
    module Commands
      # Namespace used by the extension command discovery spec.
      class ExtensionFixture < Namespace
        class << self
          def namespace_description
            "fixture"
          end
        end
      end
    end
  end
end
