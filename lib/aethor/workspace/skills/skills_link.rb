# frozen_string_literal: true

require "fileutils"

module Aethor
  module Workspace
    module Skills
      # Links a workspace app's +.agents/skills+ to the local copy of the skills repository
      # ({SkillsSource}).
      #
      # {#call} returns one status:
      # * +:skipped+: the link already points at the copy.
      # * +:changed+: linked now, replacing a missing path, a file, a link elsewhere or an empty directory.
      # * +:unsafe+: a nonempty directory is in the way; it is never replaced.
      # * +:missing_source+: the copy does not exist, so there is nothing to link to.
      class SkillsLink
        RELATIVE_PATH = ".agents/skills"

        # @param app_root [String] the app checkout
        # @param target [String, Pathname] the skills copy
        def initialize(app_root:, target:)
          @path = File.join(app_root, RELATIVE_PATH)
          @target = target.to_s
        end

        # @return [Symbol] +:skipped+, +:changed+, +:unsafe+ or +:missing_source+
        def call
          return :missing_source if @target.empty? || !File.exist?(@target)
          return :unsafe if directory? && !Dir.empty?(@path)
          return :skipped if linked?

          replace
          :changed
        end

        private

        def linked?
          File.symlink?(@path) && File.readlink(@path) == @target
        end

        # A real directory, not a link to one.
        def directory?
          !File.symlink?(@path) && File.directory?(@path)
        end

        def replace
          FileUtils.mkdir_p(File.dirname(@path))
          directory? ? Dir.rmdir(@path) : FileUtils.rm_f(@path)
          FileUtils.ln_s(@target, @path)
        end
      end
    end
  end
end
