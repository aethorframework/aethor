# frozen_string_literal: true

module Aethor
  module Boot
    # How an error no verb handled reaches the user: one line that names the verb and what went wrong,
    # and how to see more. With +-v+ the class of the error and its backtrace follow.
    module Failure
      SCOPE = "boot.failure"
      VERBOSE_FLAGS = %w[-v --verbose].freeze
      # The global option that takes a value as the next token.
      VALUE_OPTIONS = %w[-w --workspace].freeze
      # Leading backtrace lines shown with -v; the rest is the interpreter and the gems around aethor.
      BACKTRACE_LINES = 25

      module_function

      # @param error [StandardError]
      # @param argv [Array<String>] the command line
      # @return [String]
      def message(error, argv)
        headline = I18n.t("#{SCOPE}.stopped", verb: verb(argv), message: error.message.lines.first.to_s.strip)
        return [headline, I18n.t("#{SCOPE}.hint")].join("\n") unless verbose?(argv)

        [
          headline,
          error.class.name,
          *Array(error.backtrace).first(BACKTRACE_LINES).map { |line| "  #{line}" },
        ].join("\n")
      end

      # @param argv [Array<String>]
      # @return [String] +aethor <verb>+, or +aethor+ when the line names none
      def verb(argv)
        [
          "aethor",
          argv.reject.with_index { |token, index| option?(argv, token, index) }.first,
        ].compact.join(" ")
      end

      # @return [Boolean] whether +token+ is an option, or the value of the global option that takes one
      def option?(argv, token, index)
        token.start_with?("-") || (index.positive? && VALUE_OPTIONS.include?(argv[index - 1]))
      end

      # @param argv [Array<String>]
      # @return [Boolean]
      def verbose?(argv)
        argv.intersect?(VERBOSE_FLAGS)
      end
    end
  end
end
