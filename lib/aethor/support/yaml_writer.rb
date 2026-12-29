# frozen_string_literal: true

module Aethor
  module Support
    # Changes a block-style YAML document line by line, so its comments, blank lines and layout stay as they are:
    # {#set} writes a value at a key path (a scalar in place, keeping a trailing comment; a mapping key by key; the
    # missing keys at the end of the deepest mapping of the path that exists), {#rename} renames the last key of
    # a path and {#delete} removes a key with what is under it. A path it cannot place (under a flow collection, an
    # anchor, an alias or a list; a scalar where a mapping is, or the reverse) is refused with the key named, so the
    # file is edited by hand. Each change returns a new writer; {.update} writes a file atomically. Extensions use
    # it for the files they change.
    class YamlWriter
      # A change the writer does not make, with the path it is about.
      class Refused < StandardError; end

      class << self
        # @param path [String]
        # @yieldparam writer [YamlWriter] the file's text (empty when the file is missing)
        # @yieldreturn [YamlWriter]
        # @return [Boolean] whether the file changed
        # @raise [Refused]
        def update(path)
          before = File.file?(path) ? File.read(path) : ""
          after = yield(new(before)).text
          after == before ? false : write(path, after)
        end

        # @param keys [Array<String>]
        # @param reason [String]
        # @return [Refused]
        def refusal(keys, reason)
          Refused.new("#{keys.join('.')} #{reason}; edit the file by hand")
        end

        private

        def write(path, text)
          temporary = "#{path}.#{Process.pid}.tmp"
          File.write(temporary, text)
          File.rename(temporary, path)
          true
        end
      end

      # @param text [String] a block-style YAML document
      def initialize(text)
        @lines = text.lines.map { |line| Line.new(text: line.chomp) }
      end

      # @return [String]
      def text
        lines.map { |line| "#{line.text}\n" }.join
      end

      # @param path [Array<String>] the keys from the top of the document
      # @param value [Object] a scalar, a list or a mapping; a mapping (string keys) is written key by key
      # @return [YamlWriter]
      # @raise [Refused]
      def set(path, value)
        if value.is_a?(Hash) && !value.empty?
          return value.reduce(self) { |writer, (key, inner)| writer.set([*path, key.to_s], inner) }
        end

        with(Placement.new(lines:, path:).put(value))
      end

      # @param path [Array<String>]
      # @param name [String] the new name of the path's last key
      # @return [YamlWriter] unchanged when the path is missing
      # @raise [Refused] when +name+ is already a key beside it
      def rename(path, name)
        with(Placement.new(lines:, path:).rename(name))
      end

      # Removes a key and what is under it (a scalar, or a mapping with its comments); the comments and blank lines
      # around it stay. A mapping left with no key stays as an empty key.
      #
      # @param path [Array<String>]
      # @return [YamlWriter] unchanged when the path is missing
      # @raise [Refused] when the key holds a flow collection, an anchor, an alias, a tag or a block scalar, or is
      #   a list or under one
      def delete(path)
        with(Placement.new(lines:, path:).delete)
      end

      private

      attr_reader :lines

      def with(new_lines)
        self.class.new(new_lines.map { |line| "#{line.text}\n" }.join)
      end
    end
  end
end

require_relative "yaml_writer/placement"
