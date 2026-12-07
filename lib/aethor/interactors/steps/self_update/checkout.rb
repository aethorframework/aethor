# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../adapters/host/vcs/git"
require_relative "../../../support/process_runner"

module Aethor
  module Interactors
    module Steps
      module SelfUpdate
        # Updates a development checkout: fast-forward pull, then +bundle install+.
        class Checkout < ::Aethor::Interactors::Base
          SCOPE = "interactors.commands.root.self_update"

          def call
            return say_status(:checkout, translate(:checkout_check, root:), :cyan) if context.check

            update
            say_status(:ok, translate(:checkout_updated, root:), :green)
            say_status(:next, translate(:run_doctor), :cyan)
          end

          private

          def update
            context.fail!(error: translate(:git_missing)) unless git.available?
            step(:pulling, :pull_failed) { git.pull(target_path: root) }
            step(:bundling, :bundle_failed) { runner.call("bundle", "install", chdir: root) }
          end

          def root
            context.install_kind.root
          end

          def git
            context.git || Adapters::Host::Vcs::Git
          end

          def runner
            context.runner || Support::ProcessRunner
          end

          def step(pending_key, failure_key)
            spin(translate(pending_key, root:)) do |session|
              next session.success(translate(:step_done)) if yield

              message = translate(failure_key)
              session.error(message)
              fail_reported(message)
            end
          end
        end
      end
    end
  end
end
