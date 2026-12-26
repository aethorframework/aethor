# frozen_string_literal: true

module Aethor
  module Adapters
    module Capabilities
      module Ingress
        # Fits Traefik's Compose service to the workspace and the machine ({Traefik}'s hooks +join_network+ and
        # +use_docker_socket+): the Docker provider on the workspace's network and, since it reads the labels of every
        # container on the host, only on the containers of the workspace's Compose project, so two workspaces'
        # ingresses never see each other's routers (both name theirs +dashboard+, and their services may share names);
        # the Docker socket mount at the active context's socket.
        module TraefikService
          DOCKER_SOCKET = "/var/run/docker.sock"
          NETWORK_FLAG = "--providers.docker.network="
          CONSTRAINTS_FLAG = "--providers.docker.constraints="

          module_function

          # @param service [Hash] the Compose service of the ingress
          # @param network [String] the workspace namespace: its Compose network and project
          # @return [void]
          def join_network(service, network)
            command = service[:command] || service["command"]
            rewrite_command(service, fitted_command(command, network)) if command.is_a?(Array)
          end

          # @param service [Hash] the Compose service of the ingress
          # @param socket [String] the socket of the active Docker context
          # @return [void]
          def use_docker_socket(service, socket)
            key = service.key?(:volumes) ? :volumes : "volumes"
            volumes = service[key]
            service[key] = volumes.map { |volume| mount_for(volume, socket) } if volumes.is_a?(Array)
          end

          # Puts +command+ last, as the Compose file has always listed it.
          def rewrite_command(service, command)
            service.delete("command")
            service.delete(:command)
            service[:command] = command
          end

          # The command with the provider on +network+ and constrained to the project of that name, once.
          def fitted_command(command, network)
            args = command.map { |arg| network_flag(arg, network) }.reject { |arg| constraint_flag?(arg) }
            args << "#{CONSTRAINTS_FLAG}Label(`com.docker.compose.project`,`#{network}`)"
          end

          def constraint_flag?(arg)
            arg.is_a?(String) && arg.start_with?(CONSTRAINTS_FLAG)
          end

          def network_flag(arg, network)
            arg.is_a?(String) && arg.start_with?(NETWORK_FLAG) ? "#{NETWORK_FLAG}#{network}" : arg
          end

          def mount_for(volume, socket)
            return volume unless volume.is_a?(String) && volume.start_with?("#{DOCKER_SOCKET}:")

            volume.sub(DOCKER_SOCKET, socket)
          end

          private_class_method :rewrite_command, :fitted_command, :constraint_flag?, :network_flag, :mount_for
        end
      end
    end
  end
end
