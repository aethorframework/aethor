# frozen_string_literal: true

require_relative "fragment_builder"
require_relative "static_sites"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # What the verbs that start, stop, restart or read the logs of the stack can do with a node of the portal:
        # the Compose +service+ they take, or, when there is none, why (+unmanaged+). Every kind of node carries one
        # in the model, so a page decides what to offer from it and not from the kind of node.
        #
        # +unmanaged+ is one of {REASONS}.
        PortalLifecycle = Data.define(:service, :unmanaged) do
          # The reasons a node has no service: a microservice that is not cloned (+:not_cloned+), is not a Rails
          # application (+:not_rails+), has an invalid +aethor.yml+ (+:invalid_manifest+) or lacks its development
          # image (+:missing_build_file+); a capability no adapter provides (+:not_provided+) or whose module runs no
          # container (+:no_container+); a static site that is off (+:off+) or not built (+:not_built+).
          REASONS = %i[
            invalid_manifest
            missing_build_file
            no_container
            not_built
            not_cloned
            not_provided
            not_rails
            off
          ].freeze

          class << self
            # @param service [String] the Compose service the verbs take
            # @return [PortalLifecycle]
            def managed(service) = new(service:, unmanaged: nil)

            # @param reason [Symbol] one of {REASONS}
            # @return [PortalLifecycle]
            def unmanaged(reason) = new(service: nil, unmanaged: reason)

            # @param entry [#name, #absolute_path, #present?] a repository of the workspace
            # @return [PortalLifecycle] managed under its name, or unmanaged for the reason the render skips it
            def of_application(entry)
              reason = Candidate.reason(entry)
              reason ? unmanaged(reason) : managed(entry.name)
            end

            # @param offer [#name, #document] an adapter the workspace runs and the module that provides it
            # @return [PortalLifecycle] unmanaged when its module has no Compose service
            def of_capability(offer)
              offer.document.compose_path ? managed(offer.name) : unmanaged(:no_container)
            end

            # @param placement [StaticSites::Placement]
            # @return [PortalLifecycle] managed while the stack serves it; else unmanaged by its state
            def of_site(placement)
              placement.served? ? managed(placement.service) : unmanaged(placement.state)
            end
          end

          # @return [Boolean] whether a verb of the stack takes the node
          def managed? = !service.to_s.empty?
        end
      end
    end
  end
end
