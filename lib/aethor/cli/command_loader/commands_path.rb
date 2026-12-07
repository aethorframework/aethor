# frozen_string_literal: true

require_relative "../../extensions"

module Aethor
  module Cli
    class CommandLoader
      # Where command files are discovered from: the built-in tree plus extension directories.
      module CommandsPath
        COMMANDS_PATH = File.expand_path("../commands", __dir__).freeze
        THREAD_KEY = :aethor_cli_commands_path

        class << self
          # Active commands directory for the current discovery/require context.
          #
          # @return [String]
          def active
            Thread.current[THREAD_KEY] || COMMANDS_PATH
          end

          # @param path [String]
          # @yield
          # @return [Object] block result
          def with(path)
            thread = Thread.current
            previous = thread[THREAD_KEY]
            thread[THREAD_KEY] = path
            yield
          ensure
            thread[THREAD_KEY] = previous
          end

          # @return [Array<String>] extension command directories
          def extension_roots
            Extensions.commands_paths.select { |path| File.directory?(path) && !same_directory?(path) }
          end

          # @return [Array<String>] built-in directory first, then extension directories
          def roots
            [COMMANDS_PATH] + extension_roots
          end

          # @param top [String] first public path token
          # @return [String, nil] the directory holding +top+'s namespace file
          def root_for(top)
            roots.find { |root| File.file?(File.join(root, "#{top}.rb")) }
          end

          private

          def same_directory?(path)
            File.realpath(path) == File.realpath(COMMANDS_PATH)
          end
        end
      end
    end
  end
end
