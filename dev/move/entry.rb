# frozen_string_literal: true

module Dev
  class Move
    # One file that changes place.
    Entry = Data.define(:from, :to) do
      # @return [Boolean]
      def ruby?
        from.end_with?(".rb")
      end

      # @return [Boolean]
      def locale?
        from.start_with?("config/locales/")
      end

      # @return [Boolean] whether it is a Ruby file of lib/, whose nesting spells its path
      def lib_ruby?
        ruby? && from.start_with?("lib/")
      end

      # @return [Array(String, String)] where the file was and where it goes
      def pair
        [from, to]
      end

      # @param constants [Array<String>] what the file declares
      # @return [Hash{String => Object}] the entry as a handoff record
      def record(constants)
        to_h.merge(constants:).transform_keys(&:to_s)
      end

      # @return [String] the directory the file leaves
      def directory
        File.dirname(from)
      end

      # @param relative [String] a path below this entry, when the entry is a directory
      # @return [Entry]
      def join(relative)
        Entry.new(from: "#{from}/#{relative}", to: "#{to}/#{relative}")
      end
    end
  end
end
