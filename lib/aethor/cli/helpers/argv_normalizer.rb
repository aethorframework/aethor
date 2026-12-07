# frozen_string_literal: true

require_relative "../command"
require_relative "../command_loader"
require_relative "../public_contract"

module Aethor
  module Cli
    module Helpers
      # Prepares argv for Thor nested dispatch without changing the public contract.
      #
      # Space-form namespaced verbs are native Thor (`aethor <namespace> <verb>`). Colon
      # tokens are left untouched and fail as unknown commands. This helper only
      # rewrites Thor-unsafe public verbs inside typed namespaces (`inspect` →
      # `inspect_stage`), joins multi-token +help+ targets, and moves leading global
      # options after the full command path so nested dispatch still receives them.
      #
      # Standalone CLI helper (not a {Command} concern): used by {Aethor.start}
      # before Thor dispatch.
      class ArgvNormalizer
        # Global class options that take a following argv value (not +-w=PATH+ form).
        VALUED_GLOBAL_OPTIONS = %w[-w --workspace].freeze

        # Leading global options peeled from the front of argv, plus the remaining body.
        Tokens = Data.define(:leading, :body) do
          # @return [Array<String>]
          def reassemble
            depth = ArgvNormalizer.command_depth(body)
            return leading + body if depth.zero?

            body.take(depth) + leading + body.drop(depth)
          end
        end

        # Walks argv from the left, collecting flags (and valued global option args).
        class LeadingPeeler
          # @param tokens [Array<String>]
          def initialize(tokens)
            @tokens = tokens
            @index = 0
            @leading = []
          end

          # @return [Tokens]
          def call
            consume_flags
            Tokens.new(leading: @leading, body: @tokens[@index..])
          end

          private

          def consume_flags
            while (token = current) && token.start_with?("-")
              take_flag(token)
            end
          end

          def take_flag(token)
            @leading << token
            @index += 1
            return unless VALUED_GLOBAL_OPTIONS.include?(token) && !token.include?("=")

            take_value
          end

          def take_value
            value = current.to_s
            return if value.empty? || value.start_with?("-")

            @leading << value
            @index += 1
          end

          def current
            @tokens[@index]
          end
        end

        class << self
          # @param argv [Array<String>]
          # @return [Array<String>] argv safe to pass to Thor
          def normalize(argv)
            tokens = argv.dup
            peeled = LeadingPeeler.new(tokens).call
            body = peeled.body
            return tokens if body.empty?

            peeled.with(body: apply_command(body)).reassemble
          end

          # @param token [String, nil]
          # @return [Boolean]
          def namespace_key?(token)
            return false if token.to_s.empty?

            PublicContract.typed_namespace_keys.include?(token)
          end

          # @param token [Object]
          # @return [Boolean]
          def verb_name?(token)
            token.is_a?(String) && !token.empty? && !option?(token)
          end

          # How many leading body tokens form the Thor command path (ns + nested + verb,
          # or one token for a root command).
          #
          # @param body [Array<String>]
          # @return [Integer]
          def command_depth(body)
            head = body[0]
            return depth_through_namespaces(body, resolve_namespace(head)) if namespace_key?(head)

            root_command?(head) ? 1 : 0
          end

          private

          def root_command?(token)
            verb_name?(token) && Aethor::CLI.subcommand_classes.key?(Cli::CommandLoader.thor_register_name(token))
          end

          def depth_through_namespaces(body, cursor)
            depth = nested_namespace_depth(body, cursor)
            depth += 1 if verb_name?(body[depth])
            depth
          end

          def nested_namespace_depth(body, cursor)
            depth = 1
            while (token = body[depth]) && verb_name?(token) && nested_namespace?(cursor, token)
              cursor = cursor.subcommand_classes[token]
              depth += 1
            end
            depth
          end

          def apply_command(body)
            return join_help_target(body) if body[0] == "help"
            return body unless namespace_key?(body.first)

            expand_space(body)
          end

          def join_help_target(body)
            option_index = body.index { |token| option?(token) } || body.length
            target = body[1...option_index]
            return body if target.empty?

            ["help", target.join(" ")] + body[option_index..]
          end

          def expand_space(body)
            depth = command_depth(body)
            return body if depth < 2

            rewrite_leaf_verb(body, depth - 1)
          end

          def rewrite_leaf_verb(body, leaf_index)
            rewritten = body.dup
            rewritten[leaf_index] = Cli::CommandLoader.thor_register_name(body[leaf_index])
            rewritten
          end

          def resolve_namespace(key)
            Aethor::CLI.subcommand_classes[key]
          end

          def nested_namespace?(parent_class, key)
            return false unless parent_class

            child = parent_class.subcommand_classes[key]
            child.is_a?(Class) && child < Namespace
          end

          def option?(token)
            token.start_with?("-")
          end
        end
      end
    end
  end
end
