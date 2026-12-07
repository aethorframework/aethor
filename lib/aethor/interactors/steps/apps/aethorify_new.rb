# frozen_string_literal: true

require "fileutils"

require_relative "../../base"
require_relative "../../../workspace/apps/contract/standardize/aethorify_new"
require_relative "../../../support/process_runner"

module Aethor
  module Interactors
    module Steps
      module Apps
        # Runs `aethorify new ALIAS` in the product root for `aethor add NAME`.
        # `aethorify` creates the Rails API, installs the gems and applies the conventions.
        class AethorifyNew < Base
          SCOPE = "interactors.steps.apps.aethorify_new"

          def call
            error = standardize.ready_error
            return fail_ready(error) if error

            invoke
            context.gemfile_changed = true
          end

          private

          def invoke
            FileUtils.mkdir_p(standardize.chdir(dest))
            ok = false
            spin(translate(:spinning, dest: dest)) { |session| ok = finish(session) }
            fail_reported(translate(:failed_error)) unless ok
          end

          def finish(session)
            ok = Support::ProcessRunner.call(*standardize.argv(dest, *verbose_flag), chdir: standardize.chdir(dest))
            session.conclude(ok, translate(ok ? :created : :failed), failure: :error)
            ok
          end

          def fail_ready(key)
            say_status(:error, translate(key), :red)
            say_status(:warn, translate(:"#{key}_resolution"), :yellow)
            fail_reported(translate(:"#{key}_error"))
          end

          def verbose_flag
            options[:verbose] ? ["--verbose"] : []
          end

          def dest
            context.dest.to_s
          end

          def standardize
            Aethor::Workspace::Apps::Contract::Standardize::AethorifyNew
          end
        end
      end
    end
  end
end
