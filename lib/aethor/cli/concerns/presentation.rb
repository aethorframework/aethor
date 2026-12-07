# frozen_string_literal: true

require_relative "../../support/kit"

module Aethor
  module Cli
    module Concerns
      # Docker-style detail help for Thor command classes.
      #
      # Included on {Command}'s singleton class (class methods), not instances:
      # help rendering is a class-level Thor concern, parallel to how
      # {Interaction} / {Execution} expand command *instances*. Output is
      # written by {HelpRenderer}.
      module Presentation
        # Inline option defaults on the description line (Docker-style).
        #
        # @param shell [Thor::Shell]
        # @param options [Array<Thor::Option>]
        # @param group_name [String, nil]
        # @return [void]
        def print_options(shell, options, group_name = nil)
          help_renderer(shell).options(options, group_name)
        end

        # The long description of a verb: what it does in a few lines, then its examples, one per line.
        #
        # @param scope [String] the locale scope of the verb, which holds +long_desc+ and +examples+
        # @param values [Hash] interpolations of +long_desc+
        # @return [String]
        def long_help(scope, **values)
          AethorKit::Cli::HelpRenderer.long_help(
            I18n.t("#{scope}.long_desc", **values),
            Array(I18n.t("#{scope}.examples")),
          )
        end

        private

        def help_renderer(shell)
          AethorKit::Cli::HelpRenderer.new(shell, self)
        end

        def resolved_command(command_name)
          meth = normalize_command_name(command_name)
          command = all_commands[meth]
          handle_no_command_error(meth) unless command

          command
        end

        def render_command_help(shell, command)
          help_renderer(shell).header(command)
          class_options_help(shell, nil => command.options.values)
          print_exclusive_options(shell, command)
          print_at_least_one_required_options(shell, command)
        end
      end
    end
  end
end
