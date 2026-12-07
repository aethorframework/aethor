# frozen_string_literal: true

require_relative "../../support/verbosity"
require_relative "../../support/kit"
require_relative "../../pipeline/product_root"
require_relative "../../pipeline/pack/errors"
require_relative "../../pipeline/resolution/errors"
require_relative "../consent"

module Aethor
  module Cli
    module Concerns
      # Invokes interactors/flows from Thor commands and maps failures to exits.
      #
      # Included inside {Command}'s +no_commands+ block. Injects shell, prompt,
      # spinner factory, options and the {Consent} the steps ask through into the
      # interactor context; does not own help presentation. Applies
      # +-w+/+--workspace+ via {Pipeline::ProductRoot.with_explicit} (no +ENV+ change).
      module Execution
        # Errors of a pack the operator has to fix (an invalid file, a retired one). {Command#invoke_command}
        # ends a verb with their message when nothing handled them, never with a stack trace.
        PACK_ERRORS = [
          Pipeline::Pack::ValidationError,
          Pipeline::Resolution::ResolutionError,
        ].freeze

        # @param interactor [Class] interactor class to invoke
        # @param extra [Hash] additional context keys (e.g. +service:+)
        # @return [Interactor::Context]
        # @raise [Thor::Error] when the interactor reports failure with a message
        def run_interactor(interactor, **extra)
          with_product_root_override do
            Aethor::Support::Verbosity.with(verbose?) do
              result = interactor.call(**interactor_context(**extra))
              abort_failed_interactor(result) if result.failure? && !result.halted
              result
            end
          end
        end

        # A failure the interactor already showed (+result.reported+) exits without a second copy.
        # A halt ({Interactors::Base#halt}) is not a failure: the command returns and exits 0.
        #
        # @param result [Interactor::Context]
        # @return [void]
        # @raise [Thor::Error]
        def abort_failed_interactor(result)
          message = result.error.to_s
          exit 1 if result.reported || message.empty?

          raise Thor::Error, message
        end

        # Builds {TTY::Spinner} instances for long-running interactor work.
        #
        # @return [#call] callable +(message, **options) -> TTY::Spinner+
        def spinner_factory
          @spinner_factory ||= AethorKit::Spinner.method(:build)
        end

        # Resolved +-v+/+--verbose+ for this command invocation.
        #
        # Thor often parks the flag on a parent (CLI / namespace) while the leaf
        # command keeps +verbose: false+. Nested verbs also inherit an already
        # enabled {Support::Verbosity} from {Command#invoke_command}.
        #
        # @return [Boolean]
        def verbose?
          option_verbose? || Support::Verbosity.enabled?
        end

        # Runs +block+ with CLI +-w+ applied as a {Pipeline::ProductRoot} override.
        #
        # @yield
        # @return [Object] block result
        def with_product_root_override(&block)
          root = workspace_option
          return yield if root.empty?

          Pipeline::ProductRoot.with_explicit(root, &block)
        end

        private

        def option_verbose?
          Support::Verbosity.requested_in?(options) || Support::Verbosity.requested_in?(parent_options)
        end

        def workspace_option
          [options[:workspace], parent_options&.[](:workspace)]
            .map { |value| value.to_s.strip }
            .find { |value| !value.empty? }
            .to_s
        end

        def interactor_context(**extra)
          {
            shell: shell,
            prompt: prompt,
            spinner_factory: spinner_factory,
            options: interactor_options,
            consent: consent,
            **extra,
          }
        end

        # @return [Consent]
        def consent
          @consent ||= Consent.new(shell:, prompt:, options:)
        end

        # Ensures interactors see the resolved verbose flag even when Thor left
        # +options[:verbose]+ at the default +false+.
        #
        # @return [Hash]
        def interactor_options
          flag = verbose?
          return options if Support::Verbosity.requested_in?(options) == flag

          options.merge(verbose: flag, "verbose" => flag)
        end
      end
    end
  end
end
