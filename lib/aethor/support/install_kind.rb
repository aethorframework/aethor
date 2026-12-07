# frozen_string_literal: true

require "rubygems"

module Aethor
  module Support
    # Tells how the running aethor was installed.
    #
    # * +:rubygems+: aethor is loaded from a gem directory under +Gem.path+ and no Bundler
    #   Gemfile governs the process.
    # * +:checkout+: the running code is a git working tree outside +Gem.path+ (development).
    # * +:bundler+: a Bundler Gemfile governs the process (+BUNDLE_GEMFILE+ is set, which both
    #   +bundle exec+ and +bundler/setup+ do).
    # * +:unknown+: none of the above.
    class InstallKind
      GEM_NAME = "aethor"
      KINDS = %i[rubygems checkout bundler unknown].freeze
      # Root of the running code (parent of +lib/+). Read only.
      CODE_ROOT = File.expand_path("../../..", __dir__)

      # @param loaded_spec [#full_gem_path, nil] the specification aethor runs from
      # @param gem_dirs [Array<String>] RubyGems installation directories
      # @param env [#[]]
      # @param code_root [String]
      def initialize(loaded_spec: Gem.loaded_specs[GEM_NAME], gem_dirs: Gem.path, env: ENV, code_root: CODE_ROOT)
        @loaded_spec = loaded_spec
        @gem_dirs = gem_dirs
        @env = env
        @code_root = code_root
      end

      # @return [Symbol] one of {KINDS}
      def kind
        return :rubygems if rubygems?
        return :checkout if checkout?
        return :bundler if gemfile?

        :unknown
      end

      # @return [String] root of the running code (the working tree for +:checkout+)
      def root
        @code_root
      end

      private

      def rubygems?
        return false unless @loaded_spec

        !gemfile? && under_gem_path?(@loaded_spec.full_gem_path)
      end

      def checkout?
        File.exist?(File.join(@code_root, ".git")) && !under_gem_path?(@code_root)
      end

      def gemfile?
        !@env["BUNDLE_GEMFILE"].to_s.strip.empty?
      end

      def under_gem_path?(path)
        @gem_dirs.any? { |dir| path.start_with?(File.join(dir, "gems") + File::SEPARATOR) }
      end
    end
  end
end
