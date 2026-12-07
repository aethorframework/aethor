# frozen_string_literal: true

require_relative "candidate"

module Dev
  module DeadCode
    # Files of lib/ that no command run executed.
    #
    # The report runs only the commands that are safe on any machine, so a file that a command such as
    # `aethor up` needs shows here as "only the suite ran it". Those are reviewed, not deleted.
    class UnusedFiles
      # @param root [String] the checkout
      # @param evidence [Evidence]
      def initialize(root, evidence)
        @root = root
        @evidence = evidence
      end

      # @return [Array<Candidate>]
      def candidates
        Dir.glob("lib/**/*.rb", base: @root).sort.filter_map { |file| candidate(file) }
      end

      private

      def candidate(file)
        reason = @evidence.for(file)
        Candidate.new(kind: :file, key: file, location: file, evidence: reason) if reason
      end
    end
  end
end
