# frozen_string_literal: true

module Dev
  module DeadCode
    # What the two coverage sets say about one piece of code.
    class Evidence
      # @param suite [CoverageData] the suite run
      # @param commands [CoverageData] the command runs
      def initialize(suite:, commands:)
        @suite = suite
        @commands = commands
      end

      # @param file [String]
      # @param range [Range<Integer>, nil]
      # @return [String, nil] why the code looks dead, or nil when a command ran it
      def for(file, range = nil)
        return if @commands.ran?(file, range)
        return "only the suite ran it" if @suite.ran?(file, range)

        @suite[file] ? "never ran" : "never loaded"
      end
    end
  end
end
