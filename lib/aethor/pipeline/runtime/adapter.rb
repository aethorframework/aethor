# frozen_string_literal: true

require_relative "dependent_availability"
require_relative "availability"
require_relative "compose_commands"
require_relative "compose_projects"
require_relative "host_hooks"
require_relative "requests"
require_relative "schema"

module Aethor
  module Pipeline
    module Runtime
      # Contract for platform runtime adapters (compose-backed CLI runtimes).
      class Adapter
        extend DependentAvailability
        extend Availability
        extend ComposeProjects
        extend HostHooks

        class << self
          # @return [Symbol]
          def runtime_id
            raise NotImplementedError
          end

          # @return [String] CLI binary name used for local availability
          def cli_name
            raise NotImplementedError
          end

          # @param request [ExecuteRequest]
          # @return [ExecuteResult]
          def execute(request)
            new.execute(request)
          end

          # @param request [StatusRequest]
          # @return [StatusResult]
          def status(request)
            new.status(request)
          end

          # @param request [LogsRequest]
          # @return [LogsResult]
          def logs(request)
            new.logs(request)
          end

          # @param request [ExecRequest]
          # @return [ExecuteResult]
          def exec(request)
            new.exec(request)
          end
        end

        # @return [Symbol]
        def runtime_id
          self.class.runtime_id
        end

        # @param request [ExecuteRequest]
        # @return [ExecuteResult]
        def execute(request)
          compose.execute(request)
        end

        # @param request [StatusRequest]
        # @return [StatusResult]
        def status(request)
          compose.status(request)
        end

        # @param request [LogsRequest]
        # @return [LogsResult]
        def logs(request)
          compose.logs(request)
        end

        # @param request [ExecRequest]
        # @return [ExecuteResult]
        def exec(request)
          compose.exec(request)
        end

        private

        def compose
          @compose ||= ComposeCommands.new(self)
        end

        # @return [Array<String>]
        def compose_command
          raise NotImplementedError
        end
      end
    end
  end
end
