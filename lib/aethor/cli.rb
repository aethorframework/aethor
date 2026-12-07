# frozen_string_literal: true

require "thor"
require_relative "version"
require_relative "cli/command_loader"
require_relative "support/kit"

# Every command writes through the shell that shows the palette of the brand; THOR_SHELL and a Windows
# console without ANSI support keep the shell Thor picks for them.
Thor::Base.shell = AethorKit::Cli::Shell if Thor::Base.shell == Thor::Shell::Color

module Aethor
  # Thor-based command-line interface for aethor development tools.
  class CLI < Thor
    package_name "aethor"
    map ["-h", "--help"] => :help
    # Thor's built-in +tree+ lists Thor registration names; +aethor help+ is the catalog.
    remove_command :tree

    class_option :verbose,
      type: :boolean,
      aliases: "-v",
      desc: I18n.t("cli.command.options.verbose"),
      default: false

    class << self
      def exit_on_failure?
        true
      end
    end

    Cli::CommandLoader.load.each do |entry|
      next if entry.namespace && !entry.command_class.register_subcommand?

      # Thor dispatch turns "-" into "_", so hyphenated root verbs register under their
      # Thor-safe name and map the public name to it.
      register_as = Cli::CommandLoader.thor_register_name(entry.name)
      register(entry.command_class, register_as, entry.usage, entry.description)
      map(entry.name => register_as.to_sym) unless register_as == entry.name
    end

    desc "help [COMMAND]", Cli::Commands::Root::Help.description
    def help(command = nil, *)
      Cli::Commands::Root::Help.call(shell, command)
    end
  end
end
