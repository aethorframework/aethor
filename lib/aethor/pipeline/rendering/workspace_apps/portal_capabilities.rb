# frozen_string_literal: true

require "cgi"

require_relative "portal_connection"
require_relative "portal_lifecycle"
require_relative "portal_utilities"
require_relative "../../modules/registry"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # Marketplace of the capabilities the apps portal lists: one card per active adapter, and one
        # grayed card for every capability that has no active adapter.
        module PortalCapabilities
          # Where the portal is published and the shared admin credentials it may show.
          Site = Data.define(:domain, :credentials)

          # An adapter and the capability it provides.
          Offer = Data.define(:capability, :document) do
            # @return [String]
            def name = document.metadata.name

            # @return [String]
            def description = document.metadata.description

            # @return [String, nil] what its health check asks, +GET /ping+ for a route or the command it runs
            def check = document.health_probe
          end

          # What a running adapter offers: an address to open and settings to copy.
          Reach = Data.define(:href, :fields) do
            # @return [Symbol] +:link+, +:copy+ or +:active+
            def state
              return :link if href

              fields.empty? ? :active : :copy
            end
          end

          NO_REACH = Reach.new(href: nil, fields: [].freeze)

          # One portal card.
          #
          # +state+ is +:link+ (opens in a browser), +:copy+ (a value to copy), +:active+ (running,
          # nothing to open) or +:inactive+ (available, not in the profile). +description+ is the
          # one-line summary the adapter's own manifest declares; +fields+ are the connection
          # settings of a +:copy+ card. +lifecycle+ ({PortalLifecycle}) says whether a verb of the stack takes it.
          Card = Data.define(:capability, :module_name, :description, :state, :fields, :href, :check, :lifecycle) do
            class << self
              # @param offer [Offer]
              # @return [Card] an available adapter the profile does not use
              def inactive(offer)
                build(offer, NO_REACH, state: :inactive, lifecycle: PortalLifecycle.unmanaged(:not_provided))
              end

              # @param offer [Offer]
              # @param reach [Reach] how the running adapter is used
              # @return [Card]
              def running(offer, reach)
                build(offer, reach, state: reach.state, lifecycle: PortalLifecycle.of_capability(offer))
              end

              private

              def build(offer, reach, **status)
                new(
                  capability: offer.capability,
                  module_name: offer.name,
                  description: offer.description,
                  fields: reach.fields,
                  href: reach.href,
                  check: offer.check,
                  **status,
                )
              end
            end

            # @param copy [#name_for] display names, escaped for HTML
            # @param logo [#html] inline logos
            # @return [Hash] the fields the portal template reads
            def to_view(copy:, logo:)
              {
                id: copy.escape(module_name),
                capability: copy.capability_name(capability),
                description: copy.escape(description),
                adapter: copy.tool_name(module_name),
                logo: logo.html(module_name),
                state:, fields:, href:,
                lifecycle: lifecycle.to_h,
                **node(copy)
              }
            end

            private

            # @param copy [#escape, #fetch]
            # @return [Hash] what a page says besides the card: its +kind+, +icon+, +url+ (the +href+ of a card that
            #   opens), +check+ and +details+
            def node(copy)
              probe = check && copy.escape(check)
              {
                kind: copy.escape(capability),
                icon: AethorDesign::Components.kind_icon(capability),
                url: href,
                check: probe,
                details: probe ? [[copy.fetch(:detail_health), probe]] : [],
              }
            end
          end

          # Builds the cards for a set of active modules.
          class Catalog
            # @param active [Array<String>]
            # @param site [Site]
            # @param registry [Modules::Registry]
            def initialize(active, site, registry)
              @active = active
              @site = site
              @registry = registry
              @entries = PortalUtilities.for_modules(active, registry:).to_h { |entry| [entry.module_name, entry] }
            end

            # @return [Array<Card>]
            def cards
              capabilities.flat_map { |capability| cards_for(offers(capability)) }
            end

            private

            attr_reader :active, :site, :registry, :entries

            # @return [Array<String>] every capability some module provides
            def capabilities
              registry.all.flat_map { |document| document.capabilities.provides }.uniq.sort
            end

            # @param capability [String]
            # @return [Array<Offer>] one per module providing it
            def offers(capability)
              registry
                .all
                .select { |document| document.provides?(capability) }
                .map { |document| Offer.new(capability:, document:) }
            end

            # @param offers [Array<Offer>]
            # @return [Array<Card>]
            def cards_for(offers)
              live = offers.select { |offer| active.include?(offer.name) }
              live.empty? ? [Card.inactive(offers.first)] : live.map { |offer| running(offer) }
            end

            # @param offer [Offer]
            # @return [Card]
            def running(offer)
              Card.running(offer, reach(offer.name))
            end

            # @param name [String]
            # @return [Reach]
            def reach(name)
              entry = entries[name]
              return NO_REACH unless entry

              host = "#{name}.#{site.domain}"
              return Reach.new(href: CGI.escapeHTML("https://#{host}"), fields: []) if entry.https_link?

              Reach.new(href: nil, fields: connection(name, host, entry))
            end

            # The connection fields of a capability reached by host and port, or through an extension's command.
            def connection(name, host, entry)
              endpoint = PortalConnection.endpoint_for(name, host, entry.published_port)
              PortalConnection.fields(endpoint:, credentials: site.credentials)
            end
          end

          module_function

          # @param module_names [Array<String, Symbol>] active modules
          # @param site [Site]
          # @param registry [Modules::Registry]
          # @return [Array<Card>]
          def for_modules(module_names, site, registry: Modules::Registry.load)
            Catalog.new(module_names.map(&:to_s), site, registry).cards
          end
        end
      end
    end
  end
end
