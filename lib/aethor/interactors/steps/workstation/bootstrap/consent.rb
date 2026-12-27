# frozen_string_literal: true

require_relative "../../../base"
require_relative "../../../../workspace/bootstrapped_marker"
require_relative "../../../../workspace/apps/contract/contract"

module Aethor
  module Interactors
    module Steps
      module Workstation
        module Bootstrap
          # First step of the Containers phase of +aethor init+ ({Init::Containers}): one
          # consent for the host changes, access to the runtime's socket, and the repositories the
          # workspace cannot dockerize yet. Sets +install_ca+ and +start_engine+ for the
          # stack start.
          #
          # After the first run (+/.aethor/bootstrapped+) the host changes are not
          # asked again and incomplete repositories do not stop init. Halts when
          # the socket is not usable yet or the user declines a repository.
          class Consent < Base
            SKIPPED = { install_ca: false, start_engine: false }.freeze

            def call
              bootstrapped = Aethor::Workspace::BootstrappedMarker.marked?
              assign(bootstrapped ? SKIPPED : consent.host_changes)
              halt unless consent.socket_ready? && (bootstrapped || incomplete_accepted?)
            end

            private

            # @param answers [Hash{Symbol => Boolean}] +:install_ca+ and +:start_engine+ for the stack start
            def assign(answers)
              context.install_ca = answers.fetch(:install_ca)
              context.start_engine = answers.fetch(:start_engine)
            end

            def incomplete_accepted?
              return true unless consent.interactive?

              repos = Aethor::Workspace::Apps::Contract::Contract.audit.incomplete_repos
              repos.empty? || consent.continue_without?(repos)
            end
          end
        end
      end
    end
  end
end
