# frozen_string_literal: true

require_relative "commands_path"
require_relative "verb_names"

module Aethor
  module Cli
    class CommandLoader
      # Resolves a public CLI path (+"local up"+) to its command class, fail-closed.
      #
      # Resolves only namespaces that discovery would load, so alias resolution
      # cannot reach a command directory discovery does not use.
      module PublicPath
        # Public path tokens are CLI namespace/verb segments (snake or hyphen), never path separators.
        TOKEN = /\A[a-z][a-z0-9_-]*\z/

        class << self
          # @param path [String] e.g. +"local up"+, +"local tools install"+
          # @return [Class]
          def resolve(path)
            tokens = tokens_from(path)
            reject_unavailable(tokens)
            require_tokens(tokens)
            tokens.reduce(Commands) { |mod, token| mod.const_get(VerbNames.camelize(token)) }
          end

          private

          def tokens_from(path)
            tokens = path.to_s.split(/\s+/)
            raise ArgumentError, "blank alias path" if tokens.empty?

            tokens
          end

          # Fail-closed check shared by discovery and direct path resolution.
          def reject_unavailable(tokens)
            reject_unsafe_tokens(tokens)
            top = tokens.first
            return if CommandsPath.root_for(top)

            raise ArgumentError, "command namespace #{top.inspect} is not available in this installation"
          end

          def reject_unsafe_tokens(tokens)
            tokens.each do |token|
              next if token.match?(TOKEN)

              raise ArgumentError, "unsupported public command path token #{token.inspect}"
            end
          end

          def require_tokens(tokens)
            CommandsPath.with(CommandsPath.root_for(tokens.first)) do
              tokens.each_index { |index| require_token_file(File.join(tokens[0..index])) }
            end
          end

          def require_token_file(relative)
            path = File.join(CommandsPath.active, "#{relative}.rb")
            return unless File.file?(path)

            reject_path_escape(path)
            require(path)
          end

          def reject_path_escape(path)
            root = File.realpath(CommandsPath.active)
            real = File.realpath(path)
            return if real == root || real.start_with?("#{root}#{File::SEPARATOR}")

            raise ArgumentError, "public command path escapes commands directory"
          end
        end
      end
    end
  end
end
