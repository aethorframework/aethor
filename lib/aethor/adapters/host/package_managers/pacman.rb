# frozen_string_literal: true

require "open3"

require_relative "../../../support/process_runner"
require_relative "../../../support/command_check"
require_relative "../../../support/host_os"

module Aethor
  module Adapters
    module Host
      module PackageManagers
        # pacman package manager adapter (Arch and Arch-based distros).
        class Pacman
          # Host OS keys this adapter can provision tools for.
          HOST_OS_KEYS = %i[linux].freeze
          # The distributions whose own package manager it is: Arch and the distributions like it (+ID_LIKE+).
          NATIVE_RELEASE_IDS = %w[arch].freeze

          class << self
            # @return [Array<Symbol>]
            def os_keys = HOST_OS_KEYS

            # @return [Boolean] whether it is the package manager of the host's distribution
            def native?
              Aethor::Support::HostOs.os_key == :linux &&
                Aethor::Support::HostOs.release_ids.intersect?(NATIVE_RELEASE_IDS)
            end

            # @return [Boolean]
            def supports_batch_install? = true

            # @return [String]
            def command
              "pacman"
            end

            # @return [Boolean]
            def available?
              Aethor::Support::CommandCheck.new("pacman").passes?
            end

            # @param formula [String]
            # @return [Boolean]
            def install(formula)
              install_all([formula])
            end

            # Installs multiple packages in one elevated +pacman -S+ transaction.
            #
            # Always passes +--noconfirm+. An interactive "Proceed with installation?"
            # prompt means a stale +aethor+ shim or a non-adapter install path.
            #
            # @param formulas [Array<String>]
            # @return [Boolean]
            def install_all(formulas)
              packages = Array(formulas).map(&:to_s).reject(&:empty?)
              return true if packages.empty?

              elevate("-S", "--noconfirm", "--", *packages)
            end

            # @param formula [String]
            # @return [Boolean]
            def uninstall(formula)
              elevate("-R", "--noconfirm", "--", formula)
            end

            # @param formula [String]
            # @return [Boolean]
            def installed?(formula)
              _stdout, _stderr, status = Open3.capture3(command, "-Q", formula)
              status.success?
            end

            # @return [Array<String>]
            def list
              stdout, _stderr, status = Open3.capture3(command, "-Qq")
              return [] unless status.success?

              stdout.split("\n").map(&:strip).reject(&:empty?)
            end

            # @return [Boolean]
            def update
              elevate("-Sy")
            end

            # @param formula [String]
            # @return [Boolean]
            def upgrade(formula)
              elevate("-S", "--noconfirm", "--", formula)
            end

            # @param formula [String]
            # @return [String, nil]
            def version(formula)
              stdout, _stderr, status = Open3.capture3(command, "-Q", formula)
              return unless status.success?

              _name, version = stdout.strip.split(/\s+/, 2)
              version
            end

            private

            def elevate(*args)
              Support::ProcessRunner.call_interactive("sudo", command, *args)
            end
          end
        end
      end
    end
  end
end
