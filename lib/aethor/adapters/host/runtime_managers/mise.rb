# frozen_string_literal: true

require "open3"

require_relative "../../../support/process_runner"
require_relative "../../../support/command_check"

module Aethor
  module Adapters
    module Host
      module RuntimeManagers
        # Mise runtime-manager adapter.
        # Light adapter contract (operations only): install, use, uninstall, list, exec, trust.
        class Mise
          UNTRUSTED_STATUS = /:\s*untrusted\b/
          # The config files it reads in a checkout, the first being the one that pins versions.
          CONFIG_FILES = %w[mise.toml .mise.toml].freeze
          # Where it installs the runtimes it manages.
          INSTALLS = "#{File::SEPARATOR}mise#{File::SEPARATOR}installs#{File::SEPARATOR}".freeze

          class << self
            # @return [String]
            def command
              "mise"
            end

            # @return [Array<String>] the config files it reads in a checkout
            def config_files = CONFIG_FILES

            # @param ruby [String] the path of a Ruby executable
            # @return [Boolean] whether it installed that Ruby
            def manages_ruby?(ruby)
              ruby.include?(INSTALLS)
            end

            # @param path [String]
            # @return [String] the command a person runs to trust the config at +path+
            def trust_command(path)
              "#{command} trust #{path}"
            end

            # @return [Array<String>] the command that refreshes its shims after gems change
            def reshim_command
              [command, "reshim"]
            end

            # @return [Boolean]
            def available?
              Aethor::Support::CommandCheck.new(command).passes?
            end

            # @param tools [Array<String>] optional tool specs (e.g. +"ruby@3.3.0"+)
            # @param chdir [String, nil] working directory for version-file resolution
            # @return [Boolean]
            def install(*, **)
              run("install", *, **)
            end

            # @param tools [Array<String>]
            # @param chdir [String, nil]
            # @return [Boolean]
            def use(*, **)
              run("use", *, **)
            end

            # @param tools [Array<String>]
            # @return [Boolean]
            def uninstall(*tools)
              run("uninstall", *tools)
            end

            # @return [Array<String>] installed tool lines, or empty on failure
            def list
              stdout, _stderr, status = Open3.capture3(command, "list")
              return [] unless status.success?

              stdout.split("\n").map(&:strip).reject(&:empty?)
            end

            # Runs a command with mise-managed tools on PATH.
            #
            # @param command_parts [Array<String>]
            # @param chdir [String, nil]
            # @param tools [Array<String>] tool specs before +--+ (e.g. +"ruby@4.0.5"+)
            # @return [Boolean]
            def exec(*command_parts, chdir: nil, tools: [])
              run("exec", *Array(tools), "--", *command_parts, chdir: chdir)
            end

            # Marks a mise config as trusted (+mise trust+).
            #
            # @param config_file [String, nil] optional config path (defaults to cwd / +chdir+)
            # @param chdir [String, nil]
            # @return [Boolean]
            def trust(config_file = nil, chdir: nil)
              args = ["trust"]
              args << config_file if config_file
              run(*args, chdir: chdir)
            end

            # True when +mise trust --show+ reports an untrusted config for +chdir+.
            #
            # @param chdir [String]
            # @return [Boolean]
            def untrusted?(chdir:)
              capture = Support::ProcessRunner.capture(command, "trust", "--show", chdir: chdir)
              return false unless capture.success

              capture.stdout.match?(UNTRUSTED_STATUS)
            end

            private

            def run(*args, chdir: nil)
              Support::ProcessRunner.call(command, *args, chdir: chdir)
            end
          end
        end
      end
    end
  end
end
