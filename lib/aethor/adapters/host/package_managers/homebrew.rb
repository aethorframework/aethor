# frozen_string_literal: true

require "open3"

require_relative "../../../support/process_runner"
require_relative "../../../support/command_check"
require_relative "../../../support/host_os"

module Aethor
  module Adapters
    module Host
      module PackageManagers
        # Homebrew package manager adapter.
        # Light adapter contract (operations only): install, uninstall, list, update, upgrade.
        class Homebrew
          # Host OS keys this adapter can provision tools for.
          HOST_OS_KEYS = %i[macos linux].freeze

          class << self
            # @return [Array<Symbol>]
            def os_keys = HOST_OS_KEYS

            # @return [Boolean] whether it is the host's own package manager: on macOS, where the system ships none
            def native? = Aethor::Support::HostOs.os_key == :macos

            # @return [Boolean]
            def supports_batch_install? = false

            # @return [String]
            def command
              "brew"
            end

            # @return [Boolean]
            def available?
              Aethor::Support::CommandCheck.new("homebrew").passes?
            end

            # @param formula [String] Homebrew formula ref
            # @return [Boolean]
            def install(formula)
              run("install", formula)
            end

            # @param formula [String] Homebrew formula ref
            # @return [Boolean]
            def uninstall(formula)
              run("uninstall", formula)
            end

            # @param formula [String] Homebrew formula or cask ref
            # @return [Boolean] whether brew manages this formula/cask locally
            def installed?(formula)
              listed?("--formula", formula) || listed?("--cask", formula)
            end

            # @return [Array<String>] installed formula names, or empty on failure
            def list
              stdout, _stderr, status = Open3.capture3(command, "list")
              return [] unless status.success?

              stdout.split("\n").map(&:strip).reject(&:empty?)
            end

            # @return [Boolean]
            def update
              run("update")
            end

            # @param formula [String] Homebrew formula ref
            # @return [Boolean]
            def upgrade(formula)
              run("upgrade", formula)
            end

            # Defines +install_cask+, +uninstall_cask+, and +upgrade_cask+.
            # Each takes a Homebrew cask ref and passes +--cask+ to brew; returns Boolean.
            %w[install uninstall upgrade].each do |action|
              define_method(:"#{action}_cask") { |formula| run(action, "--cask", formula) }
            end

            # @param formula [String] Homebrew formula or cask ref
            # @return [String, nil] installed version when brew manages the formula
            def version(formula)
              stdout, _stderr, status = Open3.capture3(command, "list", "--versions", formula)
              return nil unless status.success?

              _name, version = stdout.strip.split(/\s+/, 2)
              version
            end

            private

            def listed?(kind, formula)
              _stdout, _stderr, status = Open3.capture3(command, "list", kind, formula)
              status.success?
            end

            def run(*args)
              Support::ProcessRunner.call(command, *args)
            end
          end
        end
      end
    end
  end
end
