# frozen_string_literal: true

require_relative "../../base"
require_relative "../../concerns/apps_portal_link"
require_relative "../../../pipeline/runtime/platform_stack"
require_relative "../../../presenters/local/stack_services"
require_relative "../../../presenters/local/status_frame"
require_relative "../../../presenters/local/status_sections"
require_relative "../../../workspace/status_facts"
require_relative "status"

module Aethor
  module Interactors
    module Steps
      module Stack
        # The frame of +aethor status+ for the whole workspace ({Presenters::Local::StatusFrame}): the header, the
        # host's and the workspace's tables and the problems. With nothing rendered yet it shows the frame and then
        # {Status} says so; when the runtime gives no JSON (it is not there, or compose prints its own table), the
        # header comes first and {Status} says the rest.
        class Frame < ::Aethor::Interactors::Base
          BRIEF = %w[STATUS IMAGE PORTS].freeze
          FULL = %w[NAME IMAGE COMMAND CREATED STATUS PORTS].freeze

          def call
            outcome = Pipeline::Runtime::PlatformStack.status(output: :json)
            containers = Presenters::Local::StackServices.containers_of(outcome)
            return fallback unless containers

            say_frame(containers)
            Status.call!(context) if outcome == :missing
          end

          private

          # The header, then what {Status} says without the JSON: the runtime it needs, or compose's own table.
          def fallback
            say_header
            Status.call!(context)
          end

          def say_frame(containers)
            source = Presenters::Local::StatusSections::Source.new(
              containers:,
              services: facts.services,
              targets:,
              drifted: facts.drifted(containers),
              moved: facts.moved,
            )
            builder = Presenters::Local::StatusSections.new(source, titles)
            say_lines(builder.sections, builder.problems, header(containers))
          end

          def say_header = say_lines([], [], header([]))

          def say_lines(sections, problems, header)
            view = Presenters::Local::StatusFrame::View.new(
              shell:,
              width: AethorKit::Logo::Capabilities.columns($stdout),
              titles:,
            )
            say(Presenters::Local::StatusFrame.new(header:, sections:, problems:, view:).lines.join("\n"))
          end

          # The portal answers only while a container of the stack runs, so the header gives its address only then.
          #
          # @param containers [Array<Presenters::Local::StackContainer>]
          def header(containers)
            Presenters::Local::StatusFrame::Header.new(
              workspace: facts.workspace_name,
              profile: facts.profile,
              host_url: facts.host_url(targets),
              workspace_url: (Interactors::Concerns::AppsPortalLink::Portal.url if containers.any?(&:running?)),
            )
          end

          def targets
            @targets ||= facts.targets
          end

          def facts = Aethor::Workspace::StatusFacts

          def titles = verbose? ? FULL : BRIEF
        end
      end
    end
  end
end
