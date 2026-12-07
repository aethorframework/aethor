# frozen_string_literal: true

require "forwardable"
require_relative "command"
require_relative "namespace"
require_relative "command_loader/discovery"
require_relative "command_loader/public_path"

module Aethor
  module Cli
    # Discovers Thor command classes from `lib/aethor/cli/commands`.
    #
    # Top-level +commands/*.rb+ define a {Group} or a {Namespace}. Commands live
    # under +commands/<name>/<verb>.rb+ (or nested namespace dirs). A group mounts
    # its children at the root (+aethor doctor+, +aethor up+);
    # a namespace is typed as the first argv token (extension namespaces).
    #
    # Extensions add command directories with the same layout (see {Extensions}).
    #
    # Thin façade: tree walking lives in {Discovery}, path resolution in {PublicPath},
    # filesystem roots in {CommandsPath}, and name mapping in {VerbNames}.
    class CommandLoader
      extend SingleForwardable

      def_single_delegators VerbNames, :thor_register_name, :public_verb_name, :camelize
      def_single_delegator PublicPath, :resolve, :command_class_for_public_path
      def_single_delegator CommandsPath, :active, :active_commands_path
      def_single_delegator CommandsPath, :with, :with_commands_path

      class << self
        # @return [Array<Entry>] groups and namespaces by name, then root commands by name
        def load
          Discovery.new.call
        end
      end
    end
  end
end
