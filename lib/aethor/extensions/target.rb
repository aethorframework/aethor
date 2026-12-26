# frozen_string_literal: true

require_relative "../adapters/hooks"
require_relative "errors"

module Aethor
  module Extensions
    # What a target says about itself: a state word, one line for +aethor status+, the lines of its detail, and
    # whether it is healthy (+aethor status NAME+ exits 1 when it is not).
    #
    # @!attribute state [Symbol] such as +:running+, +:current+, +:stale+
    # @!attribute summary [String]
    # @!attribute healthy [Boolean]
    # @!attribute details [Array<String>]
    TargetReport = Data.define(:state, :summary, :healthy, :details) do
      # @param state [Symbol]
      # @param summary [String]
      # @param healthy [Boolean]
      # @param details [Array<String>]
      def initialize(state:, summary:, healthy:, details: [])
        super
      end

      # @return [Array(Symbol, String, Symbol)] its +say_status+ line: the state, the summary, green when healthy
      #   and yellow when not
      def status_line
        [state, summary, healthy ? :green : :yellow]
      end

      # @return [Array<String>] its detail, indented under the status line
      def detail_lines
        details.map { |line| "  #{line}" }
      end

      # @return [Array(Array, Array<String>, String)] what a command prints for it: the status line, the detail
      #   lines, and the failure to report (nil while it is healthy)
      def printout
        [status_line, detail_lines, (summary unless healthy)]
      end
    end

    # A part of the workspace or of the host that an extension adds to +aethor status+ and +aethor rebuild+ besides
    # the stack's services, such as a site the extension builds or an entry in front of every stack. It answers
    # +name+ (what +aethor status NAME+ takes) and +report+ (a {TargetReport}); +rebuild+, returning a
    # {TargetReport} too, is optional. A service of +workspace.yml+ with the same name wins.
    module Target
      NAME = /\A[a-z][a-z0-9-]*\z/
      CONTRACT = %i[name report].freeze

      module_function

      # @param target [#name, #report]
      # @return [#name, #report] +target+
      # @raise [Error] when it does not answer +name+ and +report+, or its name is not a lowercase word
      def validate(target)
        unless CONTRACT.all? { |hook| Aethor::Adapters::Hooks.answers?(target, hook) }
          raise Error, "target must respond to name and report"
        end

        name = target.name.to_s
        raise Error, "invalid target name #{name.inspect}" unless name.match?(NAME)

        target
      end

      # @param target [#name, #report]
      # @return [Boolean] whether +target+ can be rebuilt
      def rebuildable?(target)
        Aethor::Adapters::Hooks.answers?(target, :rebuild)
      end
    end
  end
end
