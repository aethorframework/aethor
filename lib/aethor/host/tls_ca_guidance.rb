# frozen_string_literal: true

require_relative "../pipeline/graph/builder"
require_relative "../pipeline/networking/tls_provisioner"

module Aethor
  module Host
    # Silent predicate for whether the local CA of the TLS adapter needs trust consent.
    #
    # Operator copy lives on {Presenters::Guidance::TlsCa}.
    class TlsCaGuidance
      class << self
        # True when the profile has TLS, its tool is installed, and its CA is not yet in the OS
        # trust store.
        #
        # @return [Boolean]
        def consent_needed?
          adapter = Pipeline::Networking::TlsProvisioner.adapter_of(Pipeline::Graph::Builder.build_defaults)
          return false unless adapter&.available?

          !adapter.ca_trusted?
        end
      end
    end
  end
end
