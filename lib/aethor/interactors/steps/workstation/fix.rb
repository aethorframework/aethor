# frozen_string_literal: true

require_relative "../../base"
require_relative "install_tools"
require_relative "start_engine"
require_relative "trust_ca"
require_relative "remove_leftovers"
require_relative "../workspace/lock"

module Aethor
  module Interactors
    module Steps
      module Workstation
        # Applies the repairs of +aethor doctor --fix+ the user accepted (+context.repairs+,
        # {Pipeline::Doctor::Repair}): installs the missing host tools, starts the container engine, writes
        # the lock (also after installing tools, since it records their versions) and trusts the local HTTPS
        # CA, then deletes what a former workspace name left, after asking again. Halts when the user cancels
        # the package manager choice.
        class Fix < Base
          def call
            context.start_engine = repair?(:start_engine)
            tools_and_engine
            Steps::Workspace::Lock.call!(context) if repair?(:install_tools) || repair?(:write_lock)
            TrustCa.call!(context) if repair?(:trust_ca)
            RemoveLeftovers.call!(context) if repair?(:remove_leftovers)
          end

          private

          # InstallTools also starts the engine when asked; with no tool to install, StartEngine does.
          def tools_and_engine
            return install if repair?(:install_tools)

            StartEngine.call!(context) if context.start_engine
          end

          def install
            halt unless consent.package_manager_ready?

            InstallTools.call!(context)
          end

          def repair?(repair)
            Array(context.repairs).include?(repair)
          end
        end
      end
    end
  end
end
