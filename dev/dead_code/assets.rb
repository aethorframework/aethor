# frozen_string_literal: true

require "yaml"
require_relative "candidate"

module Dev
  module DeadCode
    # Packaged files that are not Ruby and that nothing names: Compose fragments no module lists, modules
    # no capability adapter stands for, templates no file of lib/ mentions, and built gems left in the
    # checkout.
    class Assets
      ADAPTERS = "lib/aethor/adapters/capabilities/**/*.rb"

      # @param root [String] the checkout
      def initialize(root)
        @root = root
      end

      # @return [Array<Candidate>]
      def candidates
        [*unlisted_compose, *unknown_modules, *unnamed_templates, *stray_gems]
      end

      private

      def unlisted_compose
        listed = glob("modules/*/module.yml").map { |file| yaml(file).dig("assets", "compose") }
        (glob("compose/*.yml") - listed).map { |file| Candidate.at(:asset, file, "no module.yml lists it") }
      end

      def unknown_modules
        adapters = adapter_sources
        unknown = glob("modules/*/module.yml").reject do |file|
          adapters.include?(%("#{File.basename(File.dirname(file))}"))
        end
        unknown.map { |file| Candidate.at(:asset, file, "no capability adapter names it") }
      end

      def adapter_sources
        glob(ADAPTERS).map { |file| read(file) }.join("\n")
      end

      def unnamed_templates
        sources = lib_sources
        unnamed = templates.reject { |file| sources.include?(File.basename(file, ".*")) }
        unnamed.map { |file| Candidate.at(:asset, file, "no file of lib/ names it") }
      end

      def lib_sources
        glob("lib/**/*.rb").map { |file| read(file) }.join("\n")
      end

      def templates
        glob("lib/**/templates/**/*").select { |file| File.file?(File.join(@root, file)) }
      end

      def stray_gems
        glob("*.gem").map { |file| Candidate.at(:asset, file, "a built gem left in the checkout (git-ignored)") }
      end

      def glob(pattern)
        Dir.glob(pattern, base: @root).sort
      end

      def read(file)
        File.read(File.join(@root, file))
      end

      def yaml(file)
        YAML.safe_load_file(File.join(@root, file)) || {}
      end
    end
  end
end
