# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../config/entries/repository"
require_relative "../../../pipeline/pack/workspace/parser"
require_relative "../../../pipeline/product_root"

module Aethor
  module Interactors
    module Steps
      module Workspace
        # The first step of +aethor remove NAME+: checks that workspace.yml lists the service and, with
        # +--delete+, asks before anything changes. Sets +context.service+ (the name) and +context.clone+
        # (its repository, to delete the checkout later).
        #
        # A declined question ends the verb with exit 0 and nothing changed. A name that is not a service
        # fails and lists the ones that are.
        class PlanRemoval < Base
          SCOPE = "interactors.steps.workspace.plan_removal"

          def call
            return fail_unknown unless service

            context.service = service.name
            context.clone = repository
            confirm_delete if options[:delete] && context.clone.present?
          end

          private

          def declared
            @_declared ||= Pipeline::Pack::Workspace::Parser.load.services
          end

          def service
            @_service ||= declared.find { |entry| entry.name == context.name }
          end

          def repository
            source = service.repository
            Config::Entries::Repository.new(
              root: Pipeline::ProductRoot.current,
              alias: service.name,
              remote: source.remote,
              branch: source.branch,
            )
          end

          def fail_unknown
            known = declared.empty? ? translate(:no_services) : declared.map(&:name).join(", ")
            context.fail!(error: translate(:unknown, name: context.name, known:))
          end

          # The clone may hold work that is not pushed, so it is deleted only when the person agrees.
          def confirm_delete
            return if consent.delete_clone?(context.service)

            say_status(:warn, translate(:cancelled), :yellow)
            halt
          end
        end
      end
    end
  end
end
