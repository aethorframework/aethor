# frozen_string_literal: true

require "forwardable"
require "interactor"
require "interactor/flow"
require "tty-prompt"
require_relative "../support/kit"

module Aethor
  module Interactors
    # Shared behavior for business-logic interactors invoked from Thor commands.
    #
    # Subclasses implement {#call} and may use Thor UI methods (e.g. {#say_status}),
    # {#prompt} ({TTY::Prompt}), and {#spin} ({AethorKit::Spinner}) directly. Shell,
    # prompt, spinner factory, and CLI options are injected via {.call}.
    class Base
      include Interactor
      extend Forwardable

      SHELL_METHODS = [
        :ask,
        :print_table,
        :say,
        :say_error,
        :say_status,
        :yes?,
      ].freeze

      def_delegators :shell, *SHELL_METHODS

      private

      def shell
        context.shell
      end

      def prompt
        context.prompt
      end

      def spinner_factory
        context.spinner_factory || AethorKit::Spinner.method(:build)
      end

      # Runs a long-running step with a spinner (or +say_status+ when not a TTY).
      #
      # @param message [String] pending label
      # @yieldparam session [AethorKit::Spinner::Session]
      # @return [Object] block result
      def spin(message)
        session = AethorKit::Spinner::Session.new(spinner_factory.call(message), shell, label: message)
        yield session
      ensure
        # Prints failure output a raised or unfinished step left waiting.
        AethorKit::FailureOutput.release(session) if session
      end

      # @param key [String, Symbol] key under +self.class::SCOPE+
      # @return [String]
      def translate(key, **options)
        I18n.t("#{self.class::SCOPE}.#{key}", **options)
      end

      def options
        context.options || {}
      end

      def verbose?
        options.fetch(:verbose, false)
      end

      # Fails after this interactor showed the failure (a +say_status+ error line or a spinner
      # outcome), so the command exits without printing it again ({Cli::Concerns::Execution}).
      #
      # @param message [String] the error kept on the context
      # @return [void]
      # @raise [Interactor::Failure]
      def fail_reported(message)
        context.fail!(error: message, reported: true)
      end

      # Stops the verb without an error, after this interactor said why (a declined prompt, a pack
      # whose services are not declared yet). The command exits 0 ({Cli::Concerns::Execution}).
      #
      # @return [void]
      # @raise [Interactor::Failure]
      def halt
        context.fail!(halted: true)
      end

      # The questions a verb asks in the middle of its steps ({Cli::Consent}), injected by the CLI.
      #
      # @return [Cli::Consent]
      def consent
        context.consent
      end

      protected :shell,
        :prompt,
        :spinner_factory,
        :spin,
        :translate,
        :options,
        :verbose?,
        :fail_reported,
        :halt,
        :consent
    end
  end
end
