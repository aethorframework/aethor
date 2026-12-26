# frozen_string_literal: true

module Aethor
  module Pipeline
    module Networking
      # Container networks made outside the workspace that its ingress joins (+extension.ingress_networks+), so that an
      # entry in front of several stacks reaches each ingress there. On each of them the ingress answers at
      # {.alias_for} its namespace, a name no other workspace's ingress takes; the workspace's services stay on the
      # workspace's own network only. Nothing in Compose is vendor specific here, so no adapter hook is involved.
      IngressNetworks = Data.define(:names, :namespace) do
        class << self
          # @param namespace [String] the workspace namespace (its Compose project)
          # @return [String] the name of the workspace's ingress on every network it joins
          def alias_for(namespace)
            "#{namespace}-ingress"
          end

          # @param service [Hash]
          # @return [Hash] the service's networks as a mapping, which the list form becomes; what it said is kept
          def attachments(service)
            key = service.key?("networks") ? "networks" : :networks
            service[key] = as_mapping(service[key])
          end

          private

          def as_mapping(current)
            case current
            when Array then current.to_h { |name| [name.to_s, {}] }
            when Hash then current
            else {}
            end
          end
        end

        # @param compose [Hash] the merged Compose document
        # @param service [Hash] its ingress service
        # @return [Hash] +compose+
        def join(compose, service)
          return compose if names.empty?

          self.class.attachments(service).merge!(names.to_h { |name| [name, { "aliases" => [ingress_alias] }] })
          declare(compose)
        end

        private

        def ingress_alias = self.class.alias_for(namespace)

        def declare(compose)
          networks = (compose[:networks] ||= {})
          names.each { |name| networks[name] = { "name" => name, "external" => true } }
          compose
        end
      end
    end
  end
end
