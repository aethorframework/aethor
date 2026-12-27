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
        # What aethor runs from its packaged defaults because the pack and the host do not say it: the sections a
        # +workspace.yml+ without a +local.yml+ lacks (+network+, +policy+, +capabilities+, from the example pack)
        # and the host's choices +host.yml+ does not make (from +examples/host.yml+). Writing them makes the files
        # say what runs, with nothing changed.
        Defaults = Data.define(:product_root) do
          # @return [Hash] the example's sections the pack's +workspace.yml+ lacks, when it has no +local.yml+
          def workspace_sections
            return {} if File.file?(Paths.local_configuration_path(product_root))

            own = Hash(LocalSource.workspace_raw(product_root))
            Defaults.example.slice(*LocalSource::EXAMPLE_KEYS).reject { |key, _value| own.key?(key) }
          end

          # @return [Array<String>] what the plan says of them
          def notes
            domain = workspace_sections.dig("network", "domain")
            domain ? ["network.domain is #{domain}, aethor's default; set the workspace's own"] : []
          end

          class << self
            # @param choices [Hash] the host's choices about to be written from elsewhere (a +local.yml+)
            # @return [Hash] the packaged host choices that neither +host.yml+ nor +choices+ make
            def host(choices = {})
              made = Config::HostFile.default.read.merge(choices)
              Config::HostFile.new(path: Paths.example_host_path).read.reject { |key, _value| made.key?(key) }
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
