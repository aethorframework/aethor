# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../pipeline/networking/tls_provisioner"
require_relative "../../../pipeline/networking/errors"

module Aethor
  module Interactors
    module Steps
      module Workstation
        # Trusts the local CA of the TLS adapter in the OS trust store (`aethor doctor --fix`).
        class TrustCa < ::Aethor::Interactors::Base
          SCOPE = "interactors.steps.workstation.trust_ca"

          def call
            return announce_already_trusted if provisioner.ca_trusted?
            return fail_tool_missing unless provisioner.tool_available?

            install_with_spinner
          end

          private

          def provisioner
            Pipeline::Networking::TlsProvisioner
          end

          def announce_already_trusted
            say_status(:ok, translate(:already_trusted), :green)
          end

          # The command prints the error once (Cli::Concerns::Execution).
          def fail_tool_missing
            context.fail!(error: translate(:tool_missing, tool: provisioner.tool_name))
          end

          def install_with_spinner
            spin(translate(:spinner)) { |spinner| complete_install(spinner) }
          end

          def complete_install(spinner)
            provisioner.install_ca
            spinner.success(translate(:installed))
          rescue Pipeline::Networking::NetworkingError => error
            spinner.error(translate(:failed))
            context.fail!(error: error.message)
          end
        end
      end
    end
  end
end
