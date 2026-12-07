# frozen_string_literal: true

require_relative "../adapters/registry"
require_relative "check"

module Aethor
  module Support
    # Prerequisite check for executable availability.
    #
    # Passes when `command -v <name>` resolves in PATH, meaning the required
    # command-line tool is installed and discoverable by the shell.
    class CommandCheck < Check
      def passes?
        command_available?
      end

      def label
        command_name
      end

      private

      def command_available?
        system("command -v #{command_name} >/dev/null 2>&1")
      end

      # A package manager is checked by its command (its id is not always its executable).
      def command_name
        adapter = Aethor::Adapters::Registry.find(:package_managers, name)
        adapter ? adapter.command : name
      end
    end
  end
end
