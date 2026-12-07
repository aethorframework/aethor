# frozen_string_literal: true

module Aethor
  module Cli
    module Commands
      class ExtensionGroup
        # Group command that reports itself unavailable, so the loader skips it.
        class Withheld < Command
          class << self
            def available?
              false
            end
          end

          desc "withheld", "withheld command"
          def withheld
            nil
          end

          default_task :withheld
        end
      end
    end
  end
end
