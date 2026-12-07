# frozen_string_literal: true

require "thor"
require_relative "command_path"
require_relative "concerns/presentation"
require_relative "concerns/interaction"
require_relative "concerns/execution"
require_relative "../pipeline/product_root"
require_relative "../support/verbosity"

module Aethor
  module Cli
    # Thor base for executable CLI commands (roots and verbs).
    #
    # Commands (e.g. {Commands::Root::Doctor}, {Commands::Local::Up}) subclass this
    # class. Help sections subclass {Group}; typed namespaces subclass {Namespace}.
    #
    # Concerns: {Concerns::Presentation} on the singleton; {Concerns::Interaction} /
    # {Concerns::Execution} on instances (+no_commands+).
    class Command < Thor
      # Thor's built-in +tree+ lists Thor registration names; +aethor help+ is the catalog.
      remove_command :tree

      class_option :verbose,
        type: :boolean,
        aliases: "-v",
        desc: I18n.t("cli.command.options.verbose"),
        default: false

      class_option :workspace,
        type: :string,
        aliases: "-w",
        banner: "PATH",
        desc: I18n.t("cli.command.options.workspace"),
        default: nil

      class << self
        include Concerns::Presentation

        # @return [Boolean] whether Thor should exit with a non-zero status on failure
        def exit_on_failure?
          true
        end

        # Key of a {Group} (help section such as `workspace`) or of a typed {Namespace}.
        #
        # Commands leave this +nil+; {Namespace} and {Group} subclasses provide a key.
        #
        # @return [String, nil]
        def namespace_key
          nil
        end

        # Help text shown for a namespace subcommand group.
        #
        # @return [String, nil]
        def namespace_description
          nil
        end

        # @return [Boolean]
        def namespace?
          false
        end

        # Whether the loader registers this command. Verbs override it to opt out.
        #
        # @return [Boolean]
        def available?
          true
        end

        # @param path [String] fully qualified constant name
        # @return [Class, nil] the constant when it is a {Command} subclass
        def command_class_named(path)
          Object.const_get(path).then { |const| const if self > const }
        rescue NameError
          nil
        end

        # @return [String, nil] {namespace_key} for namespace groups, +nil+ for verbs and roots
        def path_namespace_key
          namespace_key if namespace?
        end

        # Infers the command name from the Ruby class name.
        #
        # @return [String] snake_case command name (e.g. `"Doctor"` becomes `"doctor"`)
        def command_name
          name.split("::").last
            .gsub(/([a-z\d])([A-Z])/, '\1_\2')
            .downcase
        end

        # Public CLI path for Usage banners (+doctor+, +tools install+, …).
        #
        # @return [String]
        def public_cli_path
          verb = Cli::CommandLoader.public_verb_name(command_name)
          segments = CommandPath.new(self).namespace_segments
          return verb if segments.empty?

          (segments + [verb]).join(" ")
        end

        # Prefer space-form Usage for verb and root command classes.
        #
        # @param command [Thor::Command]
        # @return [String]
        def banner(command, *)
          suffix = command.usage.to_s.split(/\s+/, 2)[1].to_s
          suffix.empty? ? "aethor #{public_cli_path}" : "aethor #{public_cli_path} #{suffix}"
        end

        # Prefer detail help for verb/root default tasks so
        # +aethor implode help+ / +--help+ show method options and class options.
        # Namespace groups keep Thor's subcommand listing via +super+.
        # Covers parent subcommand dispatch that calls +Child.help(shell, true)+ for +--help+.
        #
        # @param shell [Thor::Shell]
        # @return [void]
        def help(shell, *)
          task = default_task
          if !namespace? && task && all_commands[task.to_s]
            command_help(shell, task)
          else
            super
          end
        end

        # Docker-style detail help: usage on one line, unlabeled description, then options
        # with inline defaults.
        #
        # @param shell [Thor::Shell]
        # @param command_name [String]
        # @return [void]
        def command_help(shell, command_name)
          render_command_help(shell, resolved_command(command_name))
        end
        alias_method :task_help, :command_help

        protected :print_options
      end

      no_commands do
        include Concerns::Interaction
        include Concerns::Execution

        # Applies +-w+/+--workspace+ for the verb lifetime (incl. pre-interactor pack checks).
        # Propagates CLI +-v+ into {Support::Verbosity} so nested namespaces keep
        # the flag after Thor consumes it at a parent level. A pack error nothing handled ends the
        # verb with its message ({Concerns::Execution::PACK_ERRORS}), never with a stack trace.
        #
        # @param command [Thor::Command]
        # @param args [Array]
        # @return [Object]
        def invoke_command(command, *args)
          with_product_root_override do
            propagate_verbosity { super }
          end
        rescue *Concerns::Execution::PACK_ERRORS => error
          raise Thor::Error, error.message
        end

        # @yield
        # @return [Object] block result
        def propagate_verbosity
          return yield if Support::Verbosity.enabled?
          return yield unless option_verbose?

          Support::Verbosity.with(true) { yield }
        end
      end
    end
  end
end
