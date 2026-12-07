# frozen_string_literal: true

require_relative "../../host/runtime_trust_guidance"
require_relative "../guidance"

module Aethor
  module Presenters
    module Guidance
      # Consent and remediation copy for trusting the runtime manager configs of the workspace.
      #
      # Predicates and +trust_paths+ stay on {Host::RuntimeTrustGuidance}.
      class RuntimeTrust
        include Guidance

        SCOPE = "presenters.guidance.runtime_trust"

        class << self
          # Line of the grouped +aethor init+ consent.
          #
          # @return [String]
          def consent_item
            translate(:consent_item, count: Host::RuntimeTrustGuidance.untrusted_paths.size, tool:)
          end

          # @return [String]
          def declined_message
            translate(:declined, tool:)
          end

          # @return [String] the command of the workspace runtime manager
          def tool = Host::RuntimeTrustGuidance.tool_name

          # @param path [String]
          # @return [String]
          def remediation_message(path)
            translate(:remediation, command: Host::RuntimeTrustGuidance.trust_command(path))
          end
        end
      end
    end
  end
end
