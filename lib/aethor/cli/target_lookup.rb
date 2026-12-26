# frozen_string_literal: true

require_relative "../extensions"
require_relative "../workspace/apps/app_resolver"

module Aethor
  module Cli
    # Which extension target the +APP+ of `aethor status` or `aethor rebuild` names ({Extensions::Target}). A service
    # of workspace.yml with the same name wins, so a target never hides a service.
    module TargetLookup
      module_function

      # @param app [String, nil]
      # @return [#name, #report, nil]
      def find(app)
        return if app.to_s.strip.empty?

        target = Aethor::Extensions.target(app)
        # The services are read only when a target has that name: a service name never reaches the catalog here.
        target if target && !Aethor::Workspace::Apps::AppResolver.known?(app)
      end
    end
  end
end
