# frozen_string_literal: true

require "json"

require_relative "../../../support/process_runner"

module Aethor
  module Adapters
    module Runtime
      class Docker
        # Finds the socket of the active Docker context, which the ingress adapter mounts in place of
        # +/var/run/docker.sock+. On macOS with Docker Desktop the real socket is
        # ~/.docker/run/docker.sock, and /var/run/docker.sock is absent on the host.
        module ContextSocket
          module_function

          # @return [String, nil] nil when there is no Docker context to ask
          def resolve
            result = Support::ProcessRunner.capture("docker", "context", "inspect", "--format", "{{json .}}")
            docker_host(result.stdout) if result.success
          rescue StandardError
            nil
          end

          # @param json [String]
          # @return [String, nil]
          def docker_host(json)
            JSON.parse(json).dig("Endpoints", "docker", "Host")&.delete_prefix("unix://")
          end
        end
      end
    end
  end
end
