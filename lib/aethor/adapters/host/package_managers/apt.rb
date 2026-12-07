# frozen_string_literal: true

require "open3"

require_relative "../../../support/process_runner"
require_relative "../../../support/command_check"
require_relative "docker_ce_apt"

module Aethor
  module Adapters
    module Host
      module PackageManagers
        # apt-get package manager adapter (Debian/Ubuntu/Mint and ID_LIKE siblings).
        class Apt
          # Host OS keys this adapter can provision tools for.
          HOST_OS_KEYS = %i[linux].freeze

          class << self
            # @return [Array<Symbol>]
            def os_keys = HOST_OS_KEYS

            # @return [Boolean]
            def supports_batch_install? = true

            # @return [String]
            def command
              "apt-get"
            end

            # @return [Boolean]
            def available?
              Aethor::Support::CommandCheck.new("apt").passes?
            end

            # @param formula [String]
            # @return [Boolean]
            def install(formula)
              install_all([formula])
            end

            # Installs multiple packages in one elevated +apt-get install+ transaction.
            #
            # Ensures the Docker CE apt repo once when any formula is CE-managed.
            #
            # @param formulas [Array<String>]
            # @return [Boolean]
            def install_all(formulas)
              packages = Array(formulas).map(&:to_s).reject(&:empty?)
              return true if packages.empty?
              return false if packages.any? { |pkg| DockerCeApt.managed?(pkg) } && !DockerCeApt.ensure_repo!

              elevate("install", "-y", "--", *packages)
            end

            # @param formula [String]
            # @return [Boolean]
            def uninstall(formula)
              elevate("remove", "-y", "--", formula)
            end

            # @param formula [String]
            # @return [Boolean]
            def installed?(formula)
              stdout, _stderr, status = Open3.capture3("dpkg-query", "-W", "-f=${Status}", formula)
              status.success? && stdout.include?("install ok installed")
            end

            # @return [Array<String>]
            def list
              stdout, _stderr, status = Open3.capture3("dpkg-query", "-W", "-f=${Package}\n")
              return [] unless status.success?

              stdout.split("\n").map(&:strip).reject(&:empty?)
            end

            # @return [Boolean]
            def update
              elevate("update")
            end

            # @param formula [String]
            # @return [Boolean]
            def upgrade(formula)
              elevate("install", "--only-upgrade", "-y", "--", formula)
            end

            # @param formula [String]
            # @return [String, nil]
            def version(formula)
              stdout, _stderr, status = Open3.capture3("dpkg-query", "-W", "-f=${Version}", formula)
              return unless status.success?

              version = stdout.strip
              version unless version.empty?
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
