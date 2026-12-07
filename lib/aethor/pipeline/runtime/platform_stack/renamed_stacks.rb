# frozen_string_literal: true

require_relative "../../pack/paths"
require_relative "../../pack/workspace/errors"
require_relative "../../rendering/schema"
require_relative "../../pack/workspace/namespace"
require_relative "../compose_project_name"
require_relative "../registry"
require_relative "runtime_probe"

module Aethor
  module Pipeline
    module Runtime
      class PlatformStack
        # The stacks this workspace started under a former +metadata.name+ of workspace.yml. The name is the
        # Compose project, so after a rename the stack of the old name keeps running and holds the ports
        # the new one needs. They are the projects the workspace's Compose file started under another name.
        module RenamedStacks
          class << self
            # @return [Array<String>] their names, none when the runtime is not reachable or cannot tell
            def names
              return [] unless RuntimeProbe.available?

              adapter.projects_of(ComposeProjectName.expanded_path(nil)) - [Pack::Workspace::Namespace.current]
            rescue Pack::Workspace::ValidationError
              []
            end

            # The stacks another workspace started: the one the installation was bound to before a rebind,
            # which no command reaches once the binding moved.
            #
            # @param product_root [String]
            # @return [Array<String>] their names, none when the runtime is not reachable or cannot tell
            def of_workspace(product_root)
              return [] unless RuntimeProbe.available?

              compose = File.join(Pack::Paths.render_dir(product_root), Rendering::Schema::DEFAULT_COMPOSE_FILENAME)
              adapter.projects_of(compose)
            end

            # Stops it and removes its containers and network; its volumes stay.
            #
            # @param name [String]
            # @return [Symbol] +:retired+ or +:failed+
            def retire(name)
              adapter.retire(name) ? :retired : :failed
            end

            # @param name [String]
            # @return [String] the command that does what {.retire} does, for the user to run
            def retire_command(name)
              adapter.retire_command(name).join(" ")
            end

            private

            def adapter
              Registry.fetch(RuntimeProbe.runtime_id)
            end
          end
        end
      end
    end
  end
end
