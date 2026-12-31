# frozen_string_literal: true

require_relative "status_frame"
require_relative "status_problems"
require_relative "status_row"

module Aethor
  module Presenters
    module Local
      # The tables and the problems of a frame of +aethor status+, from what the stack and the extensions say: the
      # host's targets in the host's table; in the workspace's, every container, each service that has none yet, and
      # the workspace's targets (merged into the row of their Compose service when they name one), a red led on a
      # container behind the render; and the problems ({StatusProblems}).
      class StatusSections
        # What the frame is built from: the containers of the stack, the services the workspace and its stack have
        # (with or without a container), each target's name with its report, and what is behind: the services whose
        # container runs an older configuration (+drifted+) and the inputs that moved since the render (+moved+).
        Source = Data.define(:containers, :services, :targets, :drifted, :moved) do
          def initialize(drifted: [], moved: [], **) = super
        end

        # @param source [Source]
        # @param titles [Array<String>] the columns after the first
        def initialize(source, titles)
          @source = source
          @titles = titles
        end

        # @return [Array<StatusFrame::Section>] the host's table, then the workspace's
        def sections
          [
            StatusFrame::Section.new(scope: :host, rows: host_rows),
            StatusFrame::Section.new(scope: :workspace, rows: workspace_rows),
          ]
        end

        # @return [Array<StatusFrame::Problem>] ({StatusProblems})
        def problems = StatusProblems.new(@source).all

        private

        def host_rows
          host, = partitioned
          host.map { |name, report| StatusRow.of_target(name, report, @titles) }
        end

        def workspace_rows
          (container_rows + target_rows + missing_rows).sort_by(&:name)
        end

        def container_rows
          drifted = @source.drifted
          @source.containers.map do |container|
            row = StatusRow.of_container(container, @titles).merged(by_service)
            drifted.include?(row.name) ? row.with(led: :error) : row
          end
        end

        # The workspace's targets that are not the Compose service of a row: a row of their own.
        def target_rows
          known = row_names
          workspace_targets
            .reject { |_, report| known.include?(report.view.service) }
            .map { |name, report| StatusRow.of_target(name, report, @titles) }
        end

        def missing_rows
          (@source.services.uniq - running).map { |name| StatusRow.not_created(name, @titles).merged(by_service) }
        end

        def running = @source.containers.map(&:service)

        def row_names = running | @source.services

        # The workspace's targets that are a Compose service, by that service.
        def by_service
          @by_service ||= workspace_targets.filter_map do |_, report|
            service = report.view.service
            [service, report] if service
          end.to_h
        end

        def workspace_targets = partitioned.last

        def partitioned
          @partitioned ||= @source.targets.partition { |_, report| report.view.host? }
        end
      end
    end
  end
end
