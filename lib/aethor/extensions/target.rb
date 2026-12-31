# frozen_string_literal: true

require_relative "../adapters/hooks"
require_relative "errors"

module Aethor
  module Extensions
    # Where +aethor status+ shows a target: the table of the host or the workspace's.
    TARGET_SCOPES = %i[host workspace].freeze

    # How +aethor status+ shows a target, all optional: in which table (+scope+: +:host+ for what runs once for every
    # workspace, +:workspace+ for a part of this one), the Compose service it is (+service+: its row is merged into
    # that service's), the address the host's targets offer (+url+, the +host+ line of the header), the cells of its
    # row when it has no Compose service (+uptime+, +image+, +ports+; +process+ when it runs as a process and not a
    # container) and the command that fixes it when it is not healthy (+fix+).
    TargetView = Data.define(:scope, :service, :url, :uptime, :image, :ports, :fix) do
      # @param scope [Symbol] +:host+ or +:workspace+
      # @param cells [Hash] +service+, +url+, +uptime+, +image+ (+:process+ for a process), +ports+ and +fix+, nil
      #   when it does not say
      # @raise [Error] for a scope that is not one of {TARGET_SCOPES}
      def initialize(scope: :workspace, **cells)
        raise Error, "invalid target scope #{scope.inspect}" unless TARGET_SCOPES.include?(scope)

        super(scope:, **members.drop(1).to_h { |member| [member, cells[member]] })
      end

      # @return [Boolean] whether it runs once for the host and not for this workspace
      def host? = scope == :host
    end

    # What a target says about itself: a state word, one line for +aethor status+, the lines of its detail, and
    # whether it is healthy (+aethor status NAME+ exits 1 when it is not).
    #
    # @!attribute state [Symbol] such as +:running+, +:current+, +:stale+
    # @!attribute summary [String]
    # @!attribute healthy [Boolean]
    # @!attribute details [Array<String>]
    # @!attribute view [TargetView] how +aethor status+ shows it
    TargetReport = Data.define(:state, :summary, :healthy, :details, :view) do
      # @param state [Symbol]
      # @param summary [String]
      # @param healthy [Boolean]
      # @param details [Array<String>]
      # @param view [TargetView]
      def initialize(state:, summary:, healthy:, details: [], view: TargetView.new)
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
