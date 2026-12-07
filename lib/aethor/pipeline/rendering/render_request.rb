# frozen_string_literal: true

require_relative "../networking/tls_mode"

module Aethor
  module Pipeline
    module Rendering
      # Inputs shared by every renderer invocation.
      #
      # +module_binding+ is the bound module graph, +output+ the optional artifact path, and
      # +tls+ a {Networking::TlsMode} (+SKIP+ when materializing compose for teardown).
      RenderRequest = Data.define(:module_binding, :output, :tls) do
        class << self
          # @param module_binding [Modules::Binder::Binding]
          # @param output [String, Pathname, nil]
          # @param tls [Networking::TlsMode, Symbol]
          # @return [RenderRequest]
          def build(module_binding:, output: nil, tls: Networking::TlsMode::PROVISION)
            new(module_binding:, output:, tls: Networking::TlsMode.coerce(tls))
          end
        end
      end
    end
  end
end
