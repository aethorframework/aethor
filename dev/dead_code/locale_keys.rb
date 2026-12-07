# frozen_string_literal: true

require "set"
require "yaml"
require_relative "candidate"

module Dev
  module DeadCode
    # Locale keys of config/locales/ that no code of lib/ can reach.
    #
    # Code reads a key as a full literal ("cli.commands.local.up.desc") or as a scope plus segments: the
    # scope is a string literal somewhere in lib/ (`SCOPE = "interactors.commands.app.debug"`) and the segments are
    # symbols or strings, often in another file (a shared concern calls `translate(:failed)`). A key is
    # reachable when one of its prefixes is such a scope and every remaining segment is named. A segment
    # built at run time from a name and a literal suffix or prefix (`"#{reason}_resolution"`,
    # `:"service_#{key}"`) counts when both parts are named; I18n plural forms (`one`, `other`) and host
    # OS keys (`macos`, `linux`) belong to their parent.
    class LocaleKeys
      IMPLICIT = %w[zero one two few many other macos linux debian arch unknown linux_other].freeze

      # Patterns for the scopes, and for the pieces of keys built at run time.
      module Scopes
        LITERAL = /["']([a-z][a-z0-9_]*(?:\.[a-z0-9_]+)+)/
        AFTER_INTERPOLATION = /\}\.([a-z][a-z0-9_.]*)/
        SUFFIX = /\}(_[a-z][a-z0-9_]*)/
        PREFIX = /([a-z][a-z0-9_]*_)#\{/
      end

      # Patterns for the names a segment can match.
      module Names
        STRING = /"([^"\n]*)"|'([^'\n]*)'/
        SYMBOL = /(?<![:\w]):([a-z][a-z0-9_]*)|\b([a-z][a-z0-9_]*):(?!:)/
        WORD = /[a-z][a-z0-9_]*/
      end

      # What the code of lib/ names.
      Reach = Data.define(:scopes, :names, :suffixes, :prefixes) do
        class << self
          # @param sources [String] every file of lib/, joined
          # @return [Reach]
          def of(sources)
            new(
              scopes: sources.scan(Scopes::LITERAL).flatten.to_set,
              names: named_in(sources),
              suffixes: sources.scan(Scopes::SUFFIX).flatten.to_set,
              prefixes: sources.scan(Scopes::PREFIX).flatten.to_set,
            )
          end

          private

          # Words in strings, symbols and hash keys, plus the segments after an interpolated scope
          # (`"#{SCOPE}.errors.unknown"`), which nested quotes can hide from the string scan.
          def named_in(sources)
            words = sources.scan(Names::STRING).flatten.compact.flat_map { |text| text.scan(Names::WORD) }
            after = sources.scan(Scopes::AFTER_INTERPOLATION).flatten.flat_map { |path| path.split(".") }
            (words + after + sources.scan(Names::SYMBOL).flatten.compact).to_set
          end
        end

        # @param key [String]
        # @return [Boolean]
        def key?(key)
          segments = key.split(".") - IMPLICIT
          (1..segments.size).any? { |size| scope_reaches?(segments, size) }
        end

        private

        def scope_reaches?(segments, size)
          scopes.include?(segments.first(size).join(".")) && segments.drop(size).all? { |segment| named?(segment) }
        end

        def named?(segment)
          names.include?(segment) || suffixed?(segment) || prefixed?(segment)
        end

        def suffixed?(segment)
          suffixes.any? { |suffix| segment.end_with?(suffix) && names.include?(segment.delete_suffix(suffix)) }
        end

        def prefixed?(segment)
          prefixes.any? { |prefix| segment.start_with?(prefix) && names.include?(segment.delete_prefix(prefix)) }
        end
      end

      # @param root [String] the checkout
      def initialize(root)
        @root = root
      end

      # @return [Array<Candidate>]
      def candidates
        reach = Reach.of(sources)
        keys.reject { |key, _file| reach.key?(key) }.map do |key, file|
          Candidate.new(kind: :locale_key, key:, location: file, evidence: "no code of lib/ names it")
        end
      end

      private

      def sources
        Dir.glob("lib/**/*.rb", base: @root).map { |file| File.read(File.join(@root, file)) }.join("\n")
      end

      def keys
        Dir.glob("config/locales/**/*.yml", base: @root).sort.flat_map { |file| keys_in(file) }
      end

      def keys_in(file)
        flatten(YAML.safe_load_file(File.join(@root, file)).fetch("en", {})).map { |key| [key, file] }
      end

      def flatten(tree, prefix = nil)
        tree.flat_map do |name, value|
          key = [prefix, name].compact.join(".")
          value.is_a?(Hash) ? flatten(value, key) : [key]
        end
      end
    end
  end
end
