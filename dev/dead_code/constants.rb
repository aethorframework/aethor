# frozen_string_literal: true

require_relative "candidate"

module Dev
  module DeadCode
    # Classes, modules and constants of lib/ whose name appears nowhere in lib/ but where they are defined.
    #
    # The scan is textual: a name used through `const_get` or built from a string looks unused here, which
    # is what the keep-list is for. A name used only inside its own file, off its definition line,
    # counts as used.
    class Constants
      DEFINITION = /
        ^\s*(?:class|module)\s+(?:[A-Z]\w*::)*([A-Z]\w*)
        |
        ^\s*([A-Z]\w*)\s*=\s*(?:Data\.define|Struct\.new|Class\.new|Module\.new)
      /x

      # One definition and where it is.
      Definition = Data.define(:name, :file, :line) do
        class << self
          # @param file [String]
          # @param source [String]
          # @return [Array<Definition>] the definitions in the file
          def all_in(file, source)
            source.each_line.with_index(1).filter_map do |text, line|
              match = DEFINITION.match(text)
              new(name: match.captures.compact.first, file:, line:) if match
            end
          end
        end

        # @param sources [Hash{String => String}] every file of lib/ by path
        # @return [Boolean] whether a file names the constant anywhere but on this definition
        def used_in?(sources)
          named_again_in?(sources.fetch(file)) || sources.except(file).values.any? { |source| source.match?(pattern) }
        end

        # @return [Candidate]
        def candidate
          Candidate.new(kind: :constant, key: name, location: "#{file}:#{line}", evidence: "name used nowhere in lib/")
        end

        private

        def named_again_in?(source)
          source.each_line.with_index(1).any? { |text, number| number != line && text.match?(pattern) }
        end

        def pattern
          /\b#{name}\b/
        end
      end

      # @param root [String] the checkout
      def initialize(root)
        @sources = Dir.glob("lib/**/*.rb", base: root).sort.to_h { |file| [file, File.read(File.join(root, file))] }
      end

      # @return [Array<Candidate>]
      def candidates
        definitions.reject { |definition| definition.used_in?(@sources) }.map(&:candidate)
      end

      private

      def definitions
        @sources.flat_map { |file, source| Definition.all_in(file, source) }
      end
    end
  end
end
