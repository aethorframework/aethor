# frozen_string_literal: true

require_relative "portal_connection"
require_relative "portal_icon"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # What the partials of the apps portal ask the page, so that they hold markup and no Ruby: which
        # nodes each part of the page lists, which partial draws a card, what a chip and a flyout say.
        # The partials reach it as +helpers+. The capabilities are the cards of {PortalCapabilities}, with
        # their text already escaped for HTML.
        module PortalHelpers
          # The button of a layout preset of the graph: its preset, what it says and whether it starts pressed.
          LayoutChoice = Data.define(:preset, :label, :hint, :pressed) do
            # @return [String] the name of the preset
            def name = preset.name

            # @return [String] the partial of its icon
            def icon_partial = preset.icon_partial
          end

          # A node of the portal as a partial sees it: a microservice or a capability, with its fields (+fetch+) and
          # what the page does with it. Every node has a chip in the sidebar and a flyout.
          class Node
            # @param view [Hash] the node of the model, escaped
            def initialize(view)
              @view = view
            end

            # @param key [Symbol] a field of the node in the model
            def fetch(key) = @view.fetch(key)

            # @return [String] the id of its flyout
            def flyout_id = "flyout-#{flyout_key}"

            # @return [String, nil] the address it opens, nil when it opens nothing
            def url = fetch(:url)

            # @return [String] the second line of its chip: its description, or else its address
            def line
              description = fetch(:description)
              description.empty? ? url.to_s.delete_prefix("https://") : description
            end

            # @return [Boolean] whether the line is its address
            def address_line? = fetch(:description).empty? && !url.to_s.empty?

            # @return [String] +running+ or +available+: what the led of its chip says
            def led_state = "running"

            # @param label [String] how the page calls the address
            # @return [Array<PortalConnection::Field>] the address first, then the fields it has
            def connection(label)
              [*(url && [PortalConnection::Field.new(label:, value: url)]), *fields]
            end

            private

            # @return [Array<PortalConnection::Field>] the settings the node says to copy
            def fields = []
          end

          # A workspace app (a microservice).
          class Application < Node
            # @return [Boolean]
            def service? = true

            # @return [String] its icon, the one of its language
            def tile = PortalIcon.svg(fetch(:language).fetch(:icon))

            # @return [String] its language and, when it pins one, its version, as the flyout writes it
            def who
              name, version = fetch(:language).values_at(:name, :version)
              [name, version && "<small>#{version}</small>"].compact.join(" ")
            end

            # @return [String] its name
            def title = fetch(:name)

            private

            def flyout_key = fetch(:key).tr(":", "-")
          end

          # A capability: the one an adapter provides, or the one no adapter provides yet.
          class Capability < Node
            # The partial that draws the graph card of a running capability, by how it is used.
            CARD_PARTIALS = {
              link: "capability_card_link",
              copy: "capability_card_copy",
              active: "capability_card_active",
            }.freeze

            # @return [Boolean]
            def service? = false

            # @return [Symbol] +:link+, +:copy+, +:active+ or +:inactive+
            def state = fetch(:state)

            # @return [Boolean] whether its graph card opens a flyout with its connection details
            def detailed? = state == :copy

            # @return [String] the partial that draws its card in the graph
            def card_partial = CARD_PARTIALS.fetch(state)

            # @return [String] +available+ for a capability no adapter provides yet
            def led_state = state == :inactive ? "available" : "running"

            # @return [String] its logo, the adapter's
            def tile = fetch(:logo)

            # @return [String] its adapter
            def who = fetch(:adapter)

            # @return [String] its name
            def title = fetch(:capability)

            private

            def flyout_key = fetch(:id)

            def fields = fetch(:fields)
          end

          # A section of the sidebar: its title, how many it lists and in what state, the partial that
          # draws each item and the local the partial reads it from.
          Section = Data.define(:title, :count, :kind, :items) do
            # @return [String] the partial that draws each item
            def partial = kind.partial

            # @return [Symbol] the local the partial reads the item from
            def local = kind.local
          end

          # What a section of the sidebar lists, the partial of an item and the local it reads it from.
          SectionKind = Data.define(:key, :partial, :local) do
            # @param titles [Hash{Symbol => Array(String, String)}] title and count label by key
            # @param lists [Hash{Symbol => Array}] the items by key
            # @return [Section, nil] its section, nil when it has nothing to list
            def section(titles, lists)
              items = lists.fetch(key)
              return if items.empty?

              title, count = titles.fetch(key)
              Section.new(title:, count:, kind: self, items:)
            end
          end

          # The sections of the sidebar in order.
          SECTIONS = [
            SectionKind.new(key: :sites, partial: "site_chip", local: :site),
            SectionKind.new(key: :apps, partial: "chip", local: :node),
            SectionKind.new(key: :running, partial: "chip", local: :node),
            SectionKind.new(key: :available, partial: "chip", local: :node),
          ].freeze

          # What the sidebar and the graph list: the static sites the extensions offer, the microservices, the
          # capabilities that run and the available ones.
          class Helpers
            # @return [Array<Capability>] capabilities with an active adapter
            attr_reader :running

            # @param apps [Array<Hash>] the microservices
            # @param running [Array<Hash>] cards of the capabilities with an active adapter
            # @param available [Array<Hash>] cards of the ones with none
            # @param sites [Array<Hash>] chips of the static sites (sidebar only; they are not in the graph)
            def initialize(apps, running, available, sites: [])
              @sites = sites
              @apps = apps.map { |view| Application.new(view) }
              @running = running.map { |view| Capability.new(view) }
              @available = available.map { |view| Capability.new(view) }
            end

            # @param titles [Hash{Symbol => Array(String, String)}] title and count label of the +:sites+,
            #   +:apps+, +:running+ and +:available+ sections
            # @return [Array<Section>] the sections of the sidebar, in order, without the empty ones
            def sections(titles)
              lists = { sites: @sites, apps: @apps, running: @running, available: @available }
              SECTIONS.filter_map { |kind| kind.section(titles, lists) }
            end

            # @return [Array<Node>] every node of the sidebar, each with a flyout: the microservices, then the
            #   capabilities that run and the available ones
            def nodes = [*@apps, *@running, *@available]
          end
        end
      end
    end
  end
end
