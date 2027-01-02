# frozen_string_literal: true

module Aethor
  module Pipeline
    module Runtime
      class WorkspaceLock
        LEVELS = %i[definition render node checkout].freeze
        MODES = { shared: File::LOCK_SH, exclusive: File::LOCK_EX }.freeze

        # One lock a verb needs: a level, the service it is for (nil for the definition and the render) and a mode.
        Claim = Data.define(:level, :name, :mode) do
          class << self
            # @param level [Symbol] one of {LEVELS}
            # @param mode [Symbol] +:shared+ or +:exclusive+
            # @param name [String, Symbol, nil] the service, for a node or a checkout
            # @return [Claim]
            def of(level, mode, name = nil) = new(level:, name: name&.to_s, mode:)

            # @param mode [Symbol]
            # @return [Array<Claim>] the workspace's definition
            def definition(mode) = [of(:definition, mode)]

            # @return [Array<Claim>] the render, exclusive
            def render = [of(:render, :exclusive)]

            # @param names [Array<String>] services
            # @return [Array<Claim>] their containers, exclusive
            def nodes(names) = names.map { |name| of(:node, :exclusive, name) }

            # @param names [Array<String>] services
            # @param mode [Symbol]
            # @return [Array<Claim>] their clones
            def checkouts(names, mode) = names.map { |name| of(:checkout, mode, name) }

            # @param claims [Array<Claim>]
            # @return [Array<Claim>] one for each lock file, the strongest mode asked
            def strongest(claims) = claims.group_by(&:file).values.map { |same| same.find(&:exclusive?) || same.first }
          end

          # @return [String] the lock file's name, without characters a path does not take
          def file = "#{[level, name&.gsub(/[^A-Za-z0-9_.-]/, '_')].compact.join('-')}.lock"

          # @return [Array] what orders the claims: by level, then by name
          def order = [LEVELS.index(level), name.to_s]

          # @return [String] what the message calls it
          def label = [level, name].compact.join(" ")

          # @return [Boolean] whether the claim is for a lock that lets nothing else in
          def exclusive? = mode == :exclusive

          # @return [Array(String, Symbol)] the lock file and the mode
          def entry = [file, mode]

          # @param modes [Hash{String => Symbol}] the locks this process holds, by lock file
          # @return [Boolean] whether this process holds this one already, in a mode that is enough
          # @raise [Upgrade] when it holds it shared and this claim is exclusive
          def covered_in?(modes)
            held = modes[file]
            raise Upgrade, self if held == :shared && exclusive?

            modes.key?(file)
          end
        end
      end
    end
  end
end
