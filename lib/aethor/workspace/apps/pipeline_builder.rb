# frozen_string_literal: true

require_relative "registry"
require_relative "manifest"
require_relative "detector"
require_relative "init_steps/shell_command"

module Aethor
  module Workspace
    module Apps
      # Builds the ordered capability list for a repository path and project type.
      #
      # Applies optional +.aethor/init.yml+ overrides (+disable+ / +replace+ / +append+).
      # Without a manifest, unknown repos with +bin/setup+ get a setup-only pipeline.
      class PipelineBuilder
        SETUP_SCRIPT = File.join("bin", "setup").freeze
        SETUP_COMMAND = [SETUP_SCRIPT, "--skip-server"].freeze
        MISSING = Object.new.freeze

        class << self
          # @param path [String]
          # @param project_type [Symbol]
          # @param options [Hash] +:repo+ (Aethor::Config::Entries::Repository, nil) and
          #   +:manifest+ (Aethor::Workspace::Apps::Manifest, nil)
          # @return [Array<Class>]
          def build(path:, project_type:, **options)
            new(path:, project_type:, **options).build
          end
        end

        # @param path [String]
        # @param project_type [Symbol]
        # @param repo [Aethor::Config::Entries::Repository, nil]
        # @param manifest [Object]
        def initialize(path:, project_type:, repo: nil, manifest: MISSING)
          @path = path
          @project_type = project_type
          @repo = repo
          @manifest = coerce_manifest(manifest)
        end

        # @return [Array<Class>]
        def build
          manifest.apply_to(base_pipeline)
        end

        private

        attr_reader :path, :project_type, :repo, :manifest

        def coerce_manifest(value)
          return Manifest.load(path) || NullManifest if value.equal?(MISSING)

          value || NullManifest
        end

        def base_pipeline
          return [InitSteps::ShellCommand.define(id: :app_boot, command: SETUP_COMMAND)] if unknown_with_setup?
          return [] if project_type == Detector::UNKNOWN

          Registry.capabilities_for(project_type).select do |capability|
            capability.applicable?(path, repo: repo)
          end
        end

        def unknown_with_setup?
          project_type == Detector::UNKNOWN && manifest.equal?(NullManifest) && setup_script?
        end

        def setup_script?
          File.file?(File.join(path, SETUP_SCRIPT))
        end
      end
    end
  end
end
