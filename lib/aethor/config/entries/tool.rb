# frozen_string_literal: true

require_relative "../../support/command_check"
require_relative "../../support/process_runner"
require_relative "../package_manager"

module Aethor
  module Config
    module Entries
      # Represents a host tool entry from +host.tools+ of +local.yml+.
      class Tool
        # Scalar host tool fields grouped to keep Tool under the instance-variable limit.
        Attributes = Data.define(:name, :options, :version, :required_by)

        def initialize(entry)
          @attributes = Attributes.new(*entry.values_at(:name, :options, :version, :required_by))
        end

        def name = attributes.name

        # @return [String, nil] the adapter that needs the tool (`runtime <id>`), nil for one the pack lists
        def required_by = attributes.required_by

        def options = attributes.options

        def version = attributes.version

        # Resolves the package-manager install reference for the active PM.
        #
        # @return [String, nil] formula/package name, or +nil+ when a PM-keyed map
        #   omits the active package manager
        def formula
          FormulaReference.resolve(formula_from_options, fallback_name: name)
        end

        # @return [Boolean]
        def cask?
          options_hash[:cask] == true
        end

        # @return [Boolean] whether the tool command is available on PATH, or its +probe+ (a command line) succeeds
        def present?
          probe = options_hash[:probe]
          return Support::ProcessRunner.capture(*probe).success if probe

          Aethor::Support::CommandCheck.new(presence_command).passes?
        end

        # @return [Array<Aethor::Config::Entries::Tool>]
        def install_order
          [self]
        end

        private

        attr_reader :attributes

        def formula_from_options
          case options
          when Hash
            options[:formula]
          when Array
            options.filter_map { |item| item[:formula] if item.is_a?(Hash) }.first
          end
        end

        def options_hash
          case options
          when Hash then options
          when Array then options.find { |item| item.is_a?(Hash) } || {}
          else {}
          end
        end

        def presence_command
          (options_hash[:command] || name).to_s
        end
      end

      # Resolves workstation formula scalars and package-manager maps.
      module FormulaReference
        module_function

        # @param raw [Object]
        # @param fallback_name [String]
        # @return [String, nil]
        def resolve(raw, fallback_name:)
          case raw
          when String then raw
          when Hash then lookup_map(raw)
          else fallback_name
          end
        end

        def lookup_map(map)
          package_manager = PackageManager.name
          map[package_manager.to_sym] || map[package_manager]
        end
        private_class_method :lookup_map
      end
    end
  end
end
