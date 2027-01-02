# frozen_string_literal: true

require "pathname"
require "set"
require "yaml"

require_relative "../../pack/errors"
require_relative "../../pack/workspace/parser"
require_relative "../discovery"

module Aethor
  module Pipeline
    module Runtime
      class WorkspaceClaims
        # The services the locks of a verb are for: the nodes of the last render (each with what it depends on) and the
        # services workspace.yml declares.
        class Services
          # The names a service's +depends_on+ lists: a list of names, or a map from a name to its condition.
          module DependsOn
            module_function

            # @param body [Hash, nil] a service of the Compose file
            # @return [Array<String>]
            def names(body) = Array(body.to_h["depends_on"]).map { |entry| Array(entry).first.to_s }
          end

          # @param artifact [#call] gives the rendered Compose file, when it is needed (a directory that is no workspace
          #   has none)
          def initialize(artifact = -> { Discovery.default_compose_path })
            @artifact = artifact
          end

          # @param service [String, nil]
          # @param otherwise [Array<String>] what a verb of no service takes
          # @return [Array<String>] the service alone, or +otherwise+
          def pick(service, otherwise) = service ? [service] : otherwise

          # @return [Array<String>] the services of the last render and the ones workspace.yml declares
          def nodes = [*dependencies&.keys, *declared].uniq

          # @param service [String, nil]
          # @return [Array<String>] a service and what it depends on, through every level; every node (and the service)
          #   when the service is not in the last render, or there is none
          def closure(service)
            depends = dependencies
            return [*nodes, service].compact.uniq unless service && depends&.key?(service)

            [service, *reach(service, depends, Set.new)].uniq
          end

          # @return [Array<String>] the services of workspace.yml
          def declared
            @declared ||= Pack::Workspace::Parser.load.services.map(&:name)
          rescue Pack::ValidationError, SystemCallError
            []
          end

          private

          def reach(name, depends, seen)
            Array(depends[name]).each do |dependency|
              reach(dependency, depends, seen) if seen.add?(dependency)
            end

            seen.to_a
          end

          # @return [Hash{String => Array<String>}, nil] each service of the last render and what it depends on
          def dependencies = read&.to_h { |name, body| [name.to_s, DependsOn.names(body)] }

          # @return [Hash, nil] the services of the last render, read each time: a render may have changed them
          def read
            path = @artifact.call
            return unless path&.file?

            services = (YAML.safe_load_file(path.to_s) || {})["services"]
            services if services.is_a?(Hash)
          rescue Psych::SyntaxError, SystemCallError, Pack::ValidationError
            nil
          end
        end
      end
    end
  end
end
