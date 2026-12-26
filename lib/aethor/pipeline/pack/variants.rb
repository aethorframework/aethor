# frozen_string_literal: true

require "pathname"
require "yaml"

require_relative "paths"
require_relative "schema"

module Aethor
  module Pipeline
    module Pack
      # The variants of a workspace: +.aethor/profiles/<name>.yml+ (+kind: Profile+), each a profile resolved over
      # what +workspace.yml+ declares. A variant names only what differs: it may change the +capabilities+ (the
      # keys of a map it names), turn off a capability or a service with +false+, and set the +network.domain+
      # and the +policy+ of the machine that selects it.
      #
      # {.resolve} is the rule, public so that an extension's configuration kind resolves its own files the same
      # way. {VariantCheck} says what a variant gets wrong.
      module Variants
        # One variant file. +raw+ is what the file says, with string keys; a file that is not a mapping reads as
        # an empty one ({VariantCheck} reports it).
        Variant = Data.define(:name, :raw) do
          # @return [String] the file, as messages name it
          def label
            "#{Schema::PROFILES_DIR_NAME}/#{name}.yml"
          end

          # @return [Hash] what the variant changes in the capabilities
          def capabilities
            section("capabilities")
          end

          # @return [Array<String>] the services the variant turns off
          def services_off
            section("services").select { |_name, value| value == false }.keys.map(&:to_s)
          end

          # @return [String, nil]
          def domain
            section("network")["domain"]
          end

          # @return [Hash, nil] what the variant changes in the policy
          def policy
            value = raw["policy"]
            value if value.is_a?(Hash)
          end

          private

          def section(key)
            value = raw[key]
            value.is_a?(Hash) ? value : {}
          end
        end

        module_function

        # Resolves +variant+ over +base+: what the variant does not name is inherited, a map it names is resolved
        # key by key, +false+ removes the key, and any other value replaces the base's.
        #
        # @param base [Hash] string keys
        # @param variant [Hash] string keys
        # @return [Hash]
        def resolve(base, variant)
          variant.each_with_object(base.dup) do |(key, value), resolved|
            next resolved.delete(key) if value == false

            inherited = resolved[key]
            resolved[key] = inherited.is_a?(Hash) && value.is_a?(Hash) ? resolve(inherited, value) : value
          end
        end

        # The variant that resolves +base+ to +target+ ({.resolve}'s inverse): +false+ for each key +target+ lacks,
        # and what differs in the others.
        #
        # @param base [Hash] string keys
        # @param target [Hash] string keys
        # @return [Hash]
        def difference(base, target)
          changed = target.each_with_object({}) do |(key, value), diff|
            inherited = base[key]
            diff[key] = change(inherited, value) unless inherited == value
          end
          changed.merge((base.keys - target.keys).to_h { |key| [key, false] })
        end

        # @return [Object] what a variant says for one key: the difference of two maps, else the value
        def change(inherited, value)
          inherited.is_a?(Hash) && value.is_a?(Hash) ? difference(inherited, value) : value
        end

        # @param product_root [String]
        # @return [Array<Pathname>] the variant files, by name
        def files(product_root)
          Pathname(Paths.profiles_dir(product_root)).glob("*.yml").select(&:file?).sort
        end

        # @param product_root [String]
        # @return [Array<Variant>] every variant whose file parses
        def read(product_root)
          files(product_root).filter_map do |path|
            raw = YAML.safe_load_file(path)
            Variant.new(name: path.basename(".yml").to_s, raw: raw.is_a?(Hash) ? raw : {})
          rescue Psych::Exception
            nil
          end
        end

        # @param product_root [String]
        # @param name [String, nil]
        # @return [Variant, nil]
        def find(product_root, name)
          read(product_root).find { |variant| variant.name == name }
        end
      end
    end
  end
end
