# frozen_string_literal: true

module Aethor
  module Pipeline
    module Doctor
      # What `aethor doctor --fix` can repair on this machine: +:install_tools+, +:start_engine+,
      # +:write_lock+, +:trust_ca+ and +:remove_leftovers+. A finding names the repairs that would clear it;
      # the report offers them once, in {ORDER}, and the fix applies them in that order. The last one asks
      # again before it deletes anything, so the host repairs before it are not held up by that answer.
      module Repair
        SCOPE = "pipeline.doctor.repair"
        # The command that applies them.
        COMMAND = "aethor doctor --fix"
        ORDER = %i[install_tools start_engine write_lock trust_ca remove_leftovers].freeze

        module_function

        # @param repairs [Array<Symbol>]
        # @return [Array<Symbol>] known repairs, each once, in {ORDER}
        def sorted(repairs)
          ORDER & repairs
        end

        # @param repair [Symbol]
        # @return [String] what it does, as an item of the list the fix asks about
        def description(repair)
          I18n.t("#{SCOPE}.#{repair}.description")
        end

        # @param repair [Symbol]
        # @return [String] what it does, as a clause after `aethor doctor --fix`
        def purpose(repair)
          I18n.t("#{SCOPE}.#{repair}.purpose")
        end

        # @param repairs [Array<Symbol>]
        # @return [String] what they do, as one clause: `starts the container engine and writes aethor.lock`
        def purposes(repairs)
          *rest, last = repairs.map { |repair| purpose(repair) }
          rest.empty? ? last.to_s : I18n.t("#{SCOPE}.joined", rest: rest.join(", "), last:)
        end
      end
    end
  end
end
