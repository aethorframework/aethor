# frozen_string_literal: true

module Aethor
  module Cli
    module Commands
      class ExtensionFixture
        # Verb that reports itself unavailable, so the loader skips it.
        class Hidden < Command
          class << self
            def available?
              false
            end
          end

          desc "hidden", "hidden verb"
          def hidden
            nil
          end
        end
      end
    end
  end
end
