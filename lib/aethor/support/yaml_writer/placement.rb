# frozen_string_literal: true

require "yaml"

require_relative "span"

module Aethor
  module Support
    class YamlWriter
      # An inline value the writer does not replace or descend into: a flow collection, an anchor, an alias, a
      # tag or a block scalar.
      UNPLACEABLE = /\A[\[{&*!|>]/

      # A change at one path of a document: the value of its key when it is there, else new lines at the end of
      # the deepest mapping of the path that exists; or the rename of its last key.
      Placement = Data.define(:lines, :path) do
        # @param value [Object] a scalar or a list
        # @return [Array<Line>]
        # @raise [Refused]
        def put(value)
          deepest, depth = reach
          return deepest.with_entry(nested(depth, value)) if depth < path.size

          replace(deepest.head, value)
        end

        # @param name [String]
        # @return [Array<Line>] unchanged when the path is missing
        # @raise [Refused] when +name+ is already a key beside it
        def rename(name)
          *parents, key = path
          span = Placement.new(lines:, path: parents).span
          index = span&.find(key)
          index ? renamed(span, index, name) : lines
        end

        # @return [Array<Line>] without the key of the path and what is under it; unchanged when the path is missing
        # @raise [Refused] when the key holds a flow collection, an anchor, an alias, a tag or a block scalar, or
        #   is a list
        def delete
          target = span
          return lines unless target&.head

          check_deletable(target)
          lines.dup.tap { |all| all.slice!(target.block) }
        end

        # @return [Span, nil] the lines under the whole path, nil when a key of it is missing
        def span
          deepest, depth = reach
          deepest if depth == path.size
        end

        private

        # @return [Array(Span, Integer)] the deepest span of the path that exists and how many keys reach it
        def reach(span = Span.document(lines), depth = 0)
          return [span, depth] if depth == path.size

          index = find(span, path.fetch(depth))
          index ? reach(descend(span, index, depth), depth + 1) : [span, depth]
        end

        def renamed(span, index, name)
          raise YamlWriter.refusal([*path[0...-1], name], "is already in the file") if span.find(name)

          lines.dup.tap { |all| all[index] = lines.fetch(index).renamed(name) }
        end

        def find(span, key)
          raise YamlWriter.refusal(path, "is under a list") if span.list?

          span.find(key)
        end

        def descend(span, index, depth)
          inline = lines.fetch(index).value
          if depth < path.size - 1 && !inline.empty?
            raise YamlWriter.refusal(path.take(depth + 1), "holds #{inline}, not a mapping")
          end

          span.under(index)
        end

        # @return [Hash] the keys of the path from +depth+ on, with +value+ under the last
        def nested(depth, value)
          path.drop(depth).reverse.reduce(value) { |inner, key| { key => inner } }
        end

        def replace(index, value)
          line = lines.fetch(index)
          check_replaceable(line, Span.document(lines).under(index), value)
          scalar = YAML.dump(value).delete_prefix("--- ").sub(/\n(\.\.\.\n)?\z/, "")
          lines.dup.tap { |all| all[index] = line.with_value(scalar) }
        end

        def check_deletable(target)
          inline = lines.fetch(target.head).value
          raise YamlWriter.refusal(path, "holds #{inline}") if UNPLACEABLE.match?(inline)
          raise YamlWriter.refusal(path, "is a list in the file") if target.list?
        end

        def check_replaceable(line, children, value)
          inline = line.value
          raise YamlWriter.refusal(path, "is a mapping or a list in the file") if inline.empty? && !children.empty?
          raise YamlWriter.refusal(path, "holds #{inline}") if UNPLACEABLE.match?(inline)
          raise YamlWriter.refusal(path, "is in the file; a list is not replaced") if value.is_a?(Array)
        end
      end
    end
  end
end
