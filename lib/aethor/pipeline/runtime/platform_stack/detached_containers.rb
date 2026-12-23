# frozen_string_literal: true

require_relative "../compose_project_name"
require_relative "../registry"
require_relative "compose_inspector"
require_relative "runtime_probe"

module Aethor
  module Pipeline
    module Runtime
      class PlatformStack
        # The containers of the stack that cannot start again: they are on a network that no longer exists,
        # or not on the network of the rendered stack. A start reuses them as they are, so only removing them
        # (+aethor down --remove+) lets the next start create them on the right network.
        module DetachedContainers
          class << self
            # @return [Array<String>] their names, none when the runtime is not reachable or nothing is rendered
            def names
              return [] unless RuntimeProbe.available?

              path = ComposeInspector.compose_path
              network = ComposeProjectName.rendered(path)
              return [] unless network

              Registry.fetch(RuntimeProbe.runtime_id).detached_containers(File.expand_path(path), network)
            end
          end
        end
      end
    end
  end
end
