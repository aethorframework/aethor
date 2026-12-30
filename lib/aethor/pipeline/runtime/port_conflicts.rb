# frozen_string_literal: true

require "yaml"
require_relative "../../support/process_runner"

module Aethor
  module Pipeline
    module Runtime
      # The containers of other projects that hold a host port a Compose file publishes: what stops its stack from
      # starting with "port is already allocated". Reads the file's published ports and asks the runtime's CLI
      # (the one the workspace uses, or one an extension adds) who publishes each.
      module PortConflicts
        # @!attribute port [Integer] the host port
        # @!attribute container [String] the container that publishes it
        Conflict = Data.define(:port, :container)

        HOST_PORT = /\A(?:[^:]+:)?(\d+):\d+(?:\/\w+)?\z/
        PS_FORMAT = "{{.Names}}\t{{.Ports}}"

        module_function

        # @param compose_file [String]
        # @param cli_name [String] the runtime's CLI
        # @return [Array<Conflict>] none when the file is missing or unreadable, or nothing holds its ports
        def of(compose_file, cli_name:)
          document = read(compose_file)
          project = document["name"].to_s
          published(document).flat_map { |port| conflicts_on(port, cli_name, project) }
        end

        # @return [Array<Conflict>] those of the rendered platform stack, on the workspace's runtime
        def of_platform_stack
          require_relative "platform_stack"
          of(
            PlatformStack::ComposeInspector.compose_path,
            cli_name: PlatformStack.runtime_adapter.cli_name,
          )
        end

        # @return [Array<Conflict>]
        def conflicts_on(port, cli_name, project)
          holders(port, cli_name).filter_map { |name| conflict(port, name, project) }
        end

        # @param document [Hash] a Compose document
        # @return [Array<Integer>] the host ports its services publish, once each
        def published(document)
          services = document["services"]
          return [] unless services.is_a?(Hash)

          services.values.flat_map { |service| service_ports(service) }.uniq
        end

        # @param service [Object] one Compose service
        # @return [Array<Integer>]
        def service_ports(service)
          ports = service.is_a?(Hash) ? Array(service["ports"]) : []
          ports.filter_map { |entry| host_port(entry) }
        end

        # @param entry [String, Integer, Hash] one +ports+ entry
        # @return [Integer, nil] the host port, nil for a port with none or a range
        def host_port(entry)
          return entry["published"]&.to_i if entry.is_a?(Hash)

          match = HOST_PORT.match(entry.to_s)
          match && match[1].to_i
        end

        # @param port [Integer]
        # @param cli_name [String]
        # @return [Array<String>] the names of the containers that publish +port+
        def holders(port, cli_name)
          result = Support::ProcessRunner.capture(cli_name, "ps", "--filter", "publish=#{port}", "--format", PS_FORMAT)
          return [] unless result.success

          result.stdout.lines.filter_map { |line| holder(line, port) }
        end

        # @param line [String] +name TAB ports+
        # @param port [Integer]
        # @return [String, nil] the name, when the line publishes +port+ on the host
        def holder(line, port)
          name, ports = line.chomp.split("\t", 2)
          name if name && ports.to_s.match?(/[:\]]#{port}->/)
        end

        # @return [Conflict, nil] nil for a container of the file's own project
        def conflict(port, name, project)
          return if !project.empty? && name.start_with?("#{project}-")

          Conflict.new(port:, container: name)
        end

        # @param compose_file [String]
        # @return [Hash]
        def read(compose_file)
          document = File.file?(compose_file) ? YAML.safe_load_file(compose_file, aliases: true) : nil
          document.is_a?(Hash) ? document : {}
        rescue Psych::Exception
          {}
        end
      end
    end
  end
end
