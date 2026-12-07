# frozen_string_literal: true

require "json"
require "open3"
require_relative "candidate"

module Dev
  module DeadCode
    # Methods that debride finds no call to in lib/, and that no command run executed.
    #
    # debride reads the source, so it misses calls made by name (Thor commands, `send`, an interactor
    # run by its organizer). The command runs see those calls. A method is a candidate only when both
    # agree; "only the suite ran it" means its spec may be its only caller.
    class Methods
      GEMFILE = File.join(__dir__, "Gemfile")

      # Where debride says a method is: "lib/a.rb:12-18".
      Location = Data.define(:file, :first, :last) do
        class << self
          # @param text [String]
          # @return [Location]
          def parse(text)
            file, lines = text.split(":")
            first, last = lines.split("-").map(&:to_i)
            new(file:, first:, last: last || first)
          end
        end

        # The body of the method. Its `def` line runs when the file loads, so it says nothing; a
        # one-line method (`def x = ...`, or a constant debride reports) is its own body.
        #
        # @return [Range<Integer>]
        def body
          last - first > 1 ? (first + 1)..(last - 1) : first..last
        end

        # @param evidence [Evidence]
        # @return [String, nil] why the method body looks dead, or nil when a command ran it
        def dead_reason(evidence)
          evidence.for(file, body)
        end
      end

      class << self
        # @param root [String] the checkout
        # @return [Hash{String => Array<Array(String, String)>}] debride's "missing" section
        # @raise [RuntimeError] when debride fails
        # Runs in a clean Bundler environment: a child of `bundle exec` inherits BUNDLE_LOCKFILE, and
        # resolving this Gemfile against the main lockfile rewrites it.
        def debride(root)
          output, status = Bundler.with_unbundled_env do
            Open3.capture2(environment, "bundle", "exec", "debride", "--json", "lib", "bin/aethor", chdir: root)
          end
          raise "debride failed" unless status.success?

          JSON.parse(output).fetch("missing")
        end

        private

        def environment
          { "BUNDLE_GEMFILE" => GEMFILE, "BUNDLE_LOCKFILE" => "#{GEMFILE}.lock" }
        end
      end

      # @param missing [Hash{String => Array<Array(String, String)>}] constant => [[method, "file:from-to"]]
      # @param evidence [Evidence]
      def initialize(missing, evidence)
        @missing = missing
        @evidence = evidence
      end

      # @return [Array<Candidate>]
      def candidates
        @missing.flat_map { |owner, methods| candidates_of(owner, methods) }
      end

      private

      def candidates_of(owner, methods)
        methods.filter_map { |name, location| candidate("#{owner}##{name}", location) }
      end

      def candidate(key, text)
        reason = Location.parse(text).dead_reason(@evidence)
        Candidate.new(kind: :method, key:, location: text, evidence: "no call in lib/, #{reason}") if reason
      end
    end
  end
end
