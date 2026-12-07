# frozen_string_literal: true

module Dev
  module DeadCode
    # Something the report suspects nothing uses, with the evidence that makes it suspect.
    #
    # +kind+ is :file, :method, :constant, :locale_key or :asset; +key+ identifies it in the keep-list
    # ("lib/aethor/x.rb", "Aethor::X#call", "Aethor::X", "cli.commands.x.desc", "compose/x.yml").
    Candidate = Data.define(:kind, :key, :location, :evidence) do
      class << self
        # A candidate whose key is also its location (a file).
        #
        # @param kind [Symbol]
        # @param path [String]
        # @param evidence [String]
        # @return [Candidate]
        def at(kind, path, evidence)
          new(kind:, key: path, location: path, evidence:)
        end
      end

      # @return [String] one line of the report
      def to_s
        "- `#{key}` (#{location}): #{evidence}"
      end
    end
  end
end
