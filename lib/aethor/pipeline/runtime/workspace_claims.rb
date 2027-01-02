# frozen_string_literal: true

require_relative "workspace_claims/services"
require_relative "workspace_lock"

module Aethor
  module Pipeline
    module Runtime
      # What each verb that writes a workspace needs of {WorkspaceLock}, by what the verb does: the table of
      # docs/lock-levels.md in the plan that built it. A verb asks for the locks it needs before it writes, and takes
      # the render only while it renders ({#render}).
      #
      # A node is a Compose service of the stack (the services of workspace.yml and the ones aethor adds, such as the
      # ingress); a checkout is a service of workspace.yml, the one with a clone. A start of one service takes the
      # service and what it depends on (+depends_on+, through every level), read from the last render; a render that
      # changed it takes the rest ({#start} again, after the render).
      class WorkspaceClaims
        # @param services [Services] the services of the workspace, read when a claim needs them
        # @param claim [Class] what builds the claims
        def initialize(services: Services.new, claim: WorkspaceLock::Claim)
          @services = services
          @claim = claim
        end

        # @param mode [Symbol]
        # @return [Array<WorkspaceLock::Claim>] the workspace's definition
        def definition(mode = :exclusive) = @claim.definition(mode)

        # @return [Array<WorkspaceLock::Claim>] the render, exclusive: a verb holds it only while it renders
        def render = @claim.render

        # +up+, +restart+ and +rebuild+: reads the definition and the clones, writes the containers of a service and
        # what it depends on, or of every one.
        #
        # @param service [String, nil]
        # @return [Array<WorkspaceLock::Claim>]
        def start(service: nil)
          [
            *definition(:shared),
            *@claim.nodes(@services.closure(service)),
            *@claim.checkouts(@services.pick(service, @services.declared), :shared),
          ]
        end

        # +down+: reads the definition and writes the containers of a service, or of every one. A stop does not take
        # what the service depends on: stopping a database does not stop what depends on it.
        #
        # @param service [String, nil]
        # @return [Array<WorkspaceLock::Claim>]
        def stop(service: nil)
          [*definition(:shared), *@claim.nodes(@services.pick(service, @services.nodes))]
        end

        # +sync+: reads the definition and writes the clones.
        #
        # @return [Array<WorkspaceLock::Claim>]
        def pull = [*definition(:shared), *@claim.checkouts(@services.declared, :exclusive)]

        # +sync --fresh+: purges the stack, renders and clones again.
        #
        # @return [Array<WorkspaceLock::Claim>]
        def fresh
          [*definition(:shared), *render, *@claim.nodes(@services.nodes), *clones(@services.declared)]
        end

        # +add+ of one service, and +remove+ with its clone: write the definition, the render, the containers and the
        # clone of the service.
        #
        # @param service [String]
        # @return [Array<WorkspaceLock::Claim>]
        def change(service) = [*change_without_clone(service), *clones([service])]

        # +remove+ of one service that keeps its clone.
        #
        # @param service [String]
        # @return [Array<WorkspaceLock::Claim>]
        def change_without_clone(service) = [*definition, *render, *@claim.nodes([service])]

        # +init+ (and +add+ of a repository, whose name is not known yet): the whole workspace.
        #
        # @return [Array<WorkspaceLock::Claim>]
        def everything
          [*definition, *render, *@claim.nodes(@services.nodes), *clones(@services.declared)]
        end

        private

        def clones(names) = @claim.checkouts(names, :exclusive)
      end
    end
  end
end
