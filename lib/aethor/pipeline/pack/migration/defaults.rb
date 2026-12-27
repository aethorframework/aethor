# frozen_string_literal: true

require "yaml"

require_relative "../../../config/host_file"
require_relative "../local_source"
require_relative "../paths"
require_relative "../schema"

module Aethor
  module Pipeline
    module Pack
      module Migration
        # What the files lack for aethor to run a workspace, from its packaged defaults: the sections of the example
        # pack a +workspace.yml+ lacks (+network+, with the domain +<metadata.name>.localhost+; +policy+;
        # +capabilities+) and the host's choices +host.yml+ does not make (from +examples/host.yml+).
        Defaults = Data.define(:product_root) do
          # @return [Hash] the example's sections the pack's +workspace.yml+ lacks
          def workspace_sections
            sections = Defaults.example.slice(*LocalSource::EXAMPLE_KEYS).reject { |key, _value| own.key?(key) }
            sections.key?("network") ? sections.merge("network" => { "domain" => domain }) : sections
          end

          # @return [Array<String>] what the plan says of them
          def notes
            return [] unless workspace_sections.key?("capabilities")

            ["capabilities are the example's (#{workspace_sections["capabilities"].keys.join(", ")}); keep what runs"]
          end

          private

          def own = Hash(LocalSource.workspace_raw(product_root))

          def domain
            "#{own.dig("metadata", "name")}.localhost"
          end

          class << self
            # @return [Hash] the packaged host choices +host.yml+ does not make
            def host
              made = Config::HostFile.default.read
              Config::HostFile.new(path: Paths.example_host_path).read.reject { |key, _value| made.key?(key) }
            end

            # Writes into +host.yml+ the packaged host choices it does not make.
            #
            # @return [Array<String>] the choices written
            def write_host!
              choices = host
              file = Config::HostFile.default
              choices.each { |key, value| file.write!(key, value) }
              choices.keys
            end

            # @return [Hash] the example pack's +workspace.yml+
            def example
              YAML.safe_load_file(File.join(Paths.example_root, Schema::WORKSPACE_FILE))
            end
          end
        end
      end
    end
  end
end
