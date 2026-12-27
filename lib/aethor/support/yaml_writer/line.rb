# frozen_string_literal: true

module Aethor
  module Support
    class YamlWriter
      COMMENT = /\s+#.*\z/
      KEY = /\A(?<indent> *)(?<key>[^\s#:-][^:#]*?):(?<rest>(?:\s.*)?)\z/
      MARKER = /\A(?:---|\.\.\.)(?:\s.*)?\z/

      # One line of a document, without its newline.
      Line = Data.define(:text) do
        class << self
          # @return [Line]
          def blank = new(text: "")
        end

        # @return [Integer]
        def indent = text[/\A */].size

        # @return [Boolean]
        def blank? = text.strip.empty?

        # @return [Boolean] whether it holds more than blanks, a comment or a document marker (+---+, +...+)
        def content? = !blank? && !text.lstrip.start_with?("#") && !MARKER.match?(text)

        # @return [Boolean] whether it is an item of a list
        def item? = text.lstrip.start_with?("-")

        # @return [String, nil] the key it opens
        def key = KEY.match(text)&.[](:key)

        # @return [String] what follows the key's colon, without a trailing comment
        def value = rest.sub(COMMENT, "").strip

        # @return [String] the trailing comment, with the space before it
        def comment = rest[COMMENT].to_s

        # @param scalar [String] a value as YAML writes it
        # @return [Line] the same key with +scalar+ as its value, the comment kept
        def with_value(scalar)
          Line.new(text: "#{' ' * indent}#{key}: #{scalar}#{comment}")
        end

        # @param name [String]
        # @return [Line] the same line with its key renamed
        def renamed(name)
          Line.new(text: text.sub("#{key}:", "#{name}:"))
        end

        private

        def rest = KEY.match(text).to_a.last.to_s
      end
    end
  end
end
