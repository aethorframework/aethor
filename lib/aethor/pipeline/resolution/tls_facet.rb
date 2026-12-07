# frozen_string_literal: true

require_relative "../pack/platform_document"
require_relative "schema"

module Aethor
  module Pipeline
    module Resolution
      # Derives the TLS provisioner facet from a resolved tls capability.
      module TlsFacet
        module_function

        # @param capabilities [Array<ResolvedDefinition::ResolvedCapability>]
        # @return [Pack::PlatformDocument::Tls, nil]
        def from(capabilities)
          module_name = resolved_tls_module(capabilities)
          Pack::PlatformDocument::Tls.new(implementation: module_name) if module_name
        end

        # @param capabilities [Array<ResolvedDefinition::ResolvedCapability>]
        # @return [String, nil]
        def resolved_tls_module(capabilities)
          capabilities
            .find { |capability| capability.id == :tls && capability.status == Schema::STATUS_RESOLVED }
            &.modules
            &.first
        end
      end
    end
  end
end
