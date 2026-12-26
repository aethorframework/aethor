# frozen_string_literal: true

require "forwardable"
require_relative "platform_stack/compose_inspector"
require_relative "platform_stack/compose_purge"
require_relative "platform_stack/detached_containers"
require_relative "platform_stack/image_digest"
require_relative "platform_stack/leftovers"
require_relative "platform_stack/renamed_stacks"
require_relative "platform_stack/runtime_probe"
require_relative "platform_stack/stack_lifecycle"

module Aethor
  module Pipeline
    module Runtime
      # Executes platform stack lifecycle via {Aethor::Pipeline::Runtime::Engine}.
      # Returns status symbols (or +[:ok, output]+ for {.status} / {.logs}; +:ok+ for
      # {.exec} / {.shell}); callers own UI.
      #
      # Thin façade: runtime probing lives in {RuntimeProbe}, compose artifact reads and
      # exec in {ComposeInspector}, lifecycle verbs in {StackLifecycle}, and image
      # identity in {ImageDigest}, the stacks of a former workspace name in {RenamedStacks}, what they left in
      # {Leftovers}, and the containers cut off from the network of the stack in {DetachedContainers}.
      class PlatformStack
        extend SingleForwardable

        UP_STATUS = ComposeInspector::UP_STATUS

        def_single_delegators RuntimeProbe, :available?, :availability, :unavailable_guidance, :runtime_name, :engine
        def_single_delegator RuntimeProbe, :adapter, :runtime_adapter
        def_single_delegators ComposeInspector, :running?, :status, :logs, :exec, :shell
        def_single_delegators StackLifecycle,
          :refresh,
          :start,
          :stop,
          :restart,
          :remove,
          :down,
          :rebuild,
          :prune_build_cache,
          :prune_build_history
        def_single_delegator ImageDigest, :call, :service_image_digest
        def_single_delegator ComposePurge, :call, :purge
        def_single_delegator RenamedStacks, :names, :renamed_stacks
        def_single_delegator DetachedContainers, :names, :detached_containers
        def_single_delegator Leftovers, :find, :leftovers
        def_single_delegator Leftovers, :remove, :remove_leftovers
        def_single_delegator Leftovers, :remove_volumes_command, :remove_volumes_command
        def_single_delegator RenamedStacks, :of_workspace, :stacks_of_workspace
        def_single_delegator RenamedStacks, :retire, :retire_renamed_stack
        def_single_delegator RenamedStacks, :retire_command, :retire_renamed_stack_command
      end
    end
  end
end
