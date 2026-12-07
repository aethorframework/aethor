# frozen_string_literal: true

module Aethor
  module Cli
    module Commands
      class ExtensionFixture
        # Verb that the loader mounts.
        class Visible < Command
          desc "visible", "visible verb"
          def visible
            nil
          end
        end
      end
    end
  end
end
