# frozen_string_literal: true

require_relative "command"

module Aethor
  module Cli
    # Thor subcommand typed on the command line (`tools`, `tls`, extension namespaces).
    #
    # Namespace classes mount verb classes from +commands/<ns>/<verb>.rb+.
    # Help sections whose commands mount at the root subclass {Group} instead.
    # Executable verbs subclass {Command}.
    class Namespace < Command
      class << self
        # @return [Boolean]
        def namespace?
          true
        end

        # Whether {Aethor::CLI} should register this namespace as a Thor subcommand.
        # {Group}s return +false+; their children mount as root commands instead.
        #
        # @return [Boolean]
        def register_subcommand?
          true
        end

        # Only namespaces typed on the command line prefix their commands' paths.
        #
        # @return [String, nil]
        def path_namespace_key
          namespace_key if register_subcommand?
        end

        # Defaults to the snake_case class name (`Sys` → +"sys"+).
        #
        # @return [String]
        def namespace_key
          command_name
        end

        # Short summary shown in root +aethor help+ (a catalog of sections).
        #
        # @return [String]
        # @raise [NotImplementedError] when a subclass omits an override
        def namespace_description
          raise NotImplementedError, "#{name} must implement .namespace_description"
        end

        # Attributes of this domain's entry in the root command catalog.
        #
        # @return [Hash{Symbol => Object}]
        def catalog_attributes
          {
            name: namespace_key,
            usage: "#{namespace_key} SUBCOMMAND",
            description: namespace_description,
            namespace: true,
          }
        end

        # Section heading for root +aethor help+ (without trailing colon).
        #
        # @return [String]
        def namespace_title
          I18n.t(
            "cli.namespace.title",
            name: command_name.split("_").map(&:capitalize).join(" "),
          )
        end
      end
    end
  end
end
