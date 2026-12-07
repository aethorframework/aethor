# frozen_string_literal: true

require_relative "errors"

module Aethor
  module Extensions
    # A configuration kind owned by an extension: one directory of +.aethor/+, next to +workspace.yml+
    # and +local.yml+, whose files the extension validates, builds, resolves and reconciles.
    #
    # * +contract+ responds to +validate(raw)+ (array of messages) and +build(raw)+ (document).
    #   The document responds to +mode+, which returns +name+.
    # * +resolver+ responds to +call(request)+ with a +Pack::Resolved::Request+ and returns a resolved object.
    # * +target+ responds to +build(configuration:, **selector)+ and returns a reconcile target.
    #   A target responds to +configuration+, +instance+, +kind+, +local_mode?+, +profile_segment+,
    #   +instance_segment+ and +label+.
    # * +inventory+ responds to +build(product_root, target:)+ and returns reconcile resources.
    ConfigurationKind = Data.define(:name, :directory, :contract, :resolver, :target, :inventory)

    # Uniqueness keys and construction checks for {ConfigurationKind}.
    class ConfigurationKind
      # @return [Array] values that must be unique across extensions
      def keys
        [name, directory]
      end

      # Checks the attributes of a kind and builds it.
      module Factory
        DIRECTORY_PATTERN = /\A[a-z][a-z0-9_-]*\z/
        REQUIRED_METHODS = {
          contract: %i[validate build],
          resolver: %i[call],
          target: %i[build],
          inventory: %i[build],
        }.freeze
        RESERVED_NAMES = %i[local].freeze
        # Directories of +.aethor/+ Aethor owns: the state, and the retired +configurations/+.
        RESERVED_DIRECTORIES = %w[state configurations].freeze

        module_function

        # @param attributes [Hash]
        # @return [ConfigurationKind]
        # @raise [Error] when an attribute is missing or invalid
        def build(**attributes)
          kind = ConfigurationKind.new(
            **attributes,
            name: attributes[:name].to_s.to_sym,
            directory: attributes[:directory].to_s,
          )
          verify!(kind)
        rescue ArgumentError => error
          raise Error, "invalid configuration kind: #{error.message}"
        end

        # @param kind [ConfigurationKind]
        # @return [ConfigurationKind]
        def verify!(kind)
          messages = problems(kind)
          raise Error, "invalid configuration kind #{kind.name}: #{messages.join("; ")}" unless messages.empty?

          kind
        end

        # @param kind [ConfigurationKind]
        # @return [Array<String>]
        def problems(kind)
          found = []
          found << "name is reserved" if RESERVED_NAMES.include?(kind.name)
          found.concat(directory_problems(kind.directory))
          found + REQUIRED_METHODS.filter_map { |field, methods| missing(kind, field, methods) }
        end

        # @param directory [String]
        # @return [Array<String>]
        def directory_problems(directory)
          return ["directory is invalid"] unless DIRECTORY_PATTERN.match?(directory)

          RESERVED_DIRECTORIES.include?(directory) ? ["directory is reserved"] : []
        end

        # @return [String, nil]
        def missing(kind, field, methods)
          absent = methods - kind.public_send(field).public_methods
          "#{field} must respond to #{absent.join(", ")}" unless absent.empty?
        end
      end
    end
  end
end
