# frozen_string_literal: true

require_relative "../../adapters/registry"
require_relative "errors"

module Aethor
  module Pipeline
    module Networking
      # Finds the ingress adapter for a +network.ingress+ value in {Aethor::Adapters::Registry}: the
      # built-in ones, then those extensions add with +extension.adapters(:ingress, klass)+.
      module IngressAdapters
        SCOPE = "pipeline.networking.ingress_adapters"

        module_function

        # @param ingress_id [String, Symbol]
        # @return [Class]
        # @raise [NetworkingError] when no adapter serves +ingress_id+
        def fetch(ingress_id)
          id = ingress_id.to_s
          Aethor::Adapters::Registry.find(:ingress, id) ||
            raise(NetworkingError, [I18n.t("#{SCOPE}.unknown", ingress: id)])
        end
      end
    end
  end
end
