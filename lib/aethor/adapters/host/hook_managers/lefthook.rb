# frozen_string_literal: true

require_relative "../../../support/process_runner"
require_relative "../../../support/command_check"

module Aethor
  module Adapters
    module Host
      module HookManagers
        # Lefthook git-hooks manager adapter.
        class Lefthook
          # The config files that mark a checkout as using it, the first being the usual one.
          CONFIG_FILES = %w[lefthook.yml .lefthook.yml].freeze

          class << self
            # @return [Array<String>]
            def config_files = CONFIG_FILES

            # @return [String] the command a person runs to install the hooks
            def install_command
              "#{command} install -f"
            end

            # @return [String]
            def command
              "lefthook"
            end

            # @return [Boolean]
            def available?
              Aethor::Support::CommandCheck.new(command).passes?
            end

            # @param chdir [String, nil]
            # @return [Boolean]
            def install(chdir: nil)
              Support::ProcessRunner.call(command, "install", "-f", chdir: chdir)
            end
          end
        end
      end
    end
  end
end
