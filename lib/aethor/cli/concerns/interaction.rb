# frozen_string_literal: true

require "tty-prompt"
require_relative "../../support/kit"

module Aethor
  module Cli
    module Concerns
      # Consent gates, soft-cancel announce, and interactive {TTY::Prompt} for Thor commands.
      #
      # All yes/no consent uses {#prompt_yes?} (TTY::Prompt); never +shell.yes?+ or
      # +shell.ask+. Multi-choice selection uses {#prompt}.select+. Locale strings
      # must not embed + (Y/n) + / + (y/N) + suffixes — TTY renders those.
      #
      # Included inside {Command}'s +no_commands+ block so these helpers are not
      # registered as CLI verbs. Prompts and +--force+ policy live here; domain
      # work and interactor invocation do not.
      module Interaction
        # Soft-cancel status for consent gates (caller returns; exit 0).
        #
        # @param message [String]
        # @return [void]
        def announce_cancelled(message)
          shell.say_status(:warn, message, :yellow)
        end

        # Pipeline consent gate (+workspace trust+). Enter = yes. +--force+ skips the prompt and
        # proceeds. On decline, announces +cancel_message+ and returns +false+.
        #
        # @param message [String]
        # @param cancel_message [String]
        # @return [Boolean]
        def confirm_to_proceed?(message, cancel_message:)
          proceed_unless_declined(cancel_message) { prompt.yes?(message) }
        end

        # Like {#confirm_to_proceed?} but Enter = no (destructive pipelines).
        #
        # @param message [String]
        # @param cancel_message [String]
        # @return [Boolean]
        def confirm_to_proceed_default_no?(message, cancel_message:)
          proceed_unless_declined(cancel_message) { prompt.yes?(message, default: false) }
        end

        # Y/n confirm via {TTY::Prompt} (Enter = yes). +--force+ returns +true+ without prompting.
        #
        # @param message [String]
        # @return [Boolean]
        def prompt_yes?(message)
          force_flag? || prompt.yes?(message)
        end

        # @param prompt [String]
        # @return [Boolean]
        def confirm_default?(prompt)
          prompt_yes?(prompt)
        end

        # @return [Boolean] +options[:force]+ or +options[:yes]+ (+aethor init --yes+) when present
        def force_flag?
          options.fetch(:force, false) || options.fetch(:yes, false)
        end

        # @param cancel_message [String]
        # @yieldreturn [Boolean] interactive answer, consulted unless +--force+
        # @return [Boolean]
        def proceed_unless_declined(cancel_message)
          return true if force_flag? || yield

          announce_cancelled(cancel_message)
          false
        end

        # The colors of the prompts: the chosen answer in the violet of the brand, the help in Fog, the
        # errors in coral.
        PROMPT_COLORS = {
          active_color: :accent,
          help_color: :muted,
          error_color: :error,
        }.freeze

        # Interactive prompts ({TTY::Prompt}) in the palette of the brand, memoized per command instance.
        #
        # @return [TTY::Prompt]
        def prompt
          @prompt ||= TTY::Prompt.new(
            **PROMPT_COLORS.transform_values { |role| AethorKit::Style.painter(role) },
          )
        end
      end
    end
  end
end
