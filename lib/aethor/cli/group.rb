# frozen_string_literal: true

require_relative "namespace"

module Aethor
  module Cli
    # Help section that owns root commands (+aethor up+, +aethor doctor+, …).
    #
    # A group is never typed on the command line: its children mount directly
    # on {Aethor::CLI}, and the group only titles their section in +aethor help+.
    # Groups live in +commands/<group>.rb+ with their commands in +commands/<group>/+.
    class Group < Namespace
      class << self
        # @return [Boolean]
        def register_subcommand?
          false
        end
      end
    end
  end
end
