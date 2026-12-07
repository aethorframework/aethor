# frozen_string_literal: true

module Aethor
  module Cli
    class CommandLoader
      # Public CLI verb names versus Thor registration names and class constants.
      module VerbNames
        # Public CLI verb → Thor registration name (Thor-forbidden names, names that
        # would shadow Ruby methods on {Aethor::CLI}, and hyphenated verbs).
        THOR_REGISTER_NAMES = {
          "shell" => "open_shell",
          "inspect" => "inspect_stage",
          "exec" => "exec_command",
          "test" => "run_tests",
          "self-update" => "self_update",
        }.freeze

        # Thor registration name → public CLI verb (inverse of {THOR_REGISTER_NAMES}).
        PUBLIC_VERB_NAMES = THOR_REGISTER_NAMES.invert.freeze

        class << self
          # @param verb [String]
          # @return [String]
          def thor_register_name(verb)
            THOR_REGISTER_NAMES.fetch(verb, verb)
          end

          # Public CLI verb for a Thor registration key (inverse of {.thor_register_name}).
          #
          # @param register_as [String]
          # @return [String]
          def public_verb_name(register_as)
            PUBLIC_VERB_NAMES.fetch(register_as, register_as)
          end

          # @param name [String] snake_case file basename
          # @return [String] constant name
          def camelize(name)
            name.split("_").map(&:capitalize).join
          end
        end
      end
    end
  end
end
