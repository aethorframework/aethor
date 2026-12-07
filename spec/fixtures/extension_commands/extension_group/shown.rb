# frozen_string_literal: true

module Aethor
  module Cli
    module Commands
      class ExtensionGroup
        # Group command that the loader mounts at the root.
        class Shown < Command
          desc "shown", "shown command"
          def shown
            nil
          end

          default_task :shown
        end
      end
    end
  end
end
