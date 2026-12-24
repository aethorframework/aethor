# frozen_string_literal: true

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # What the partials of the apps portal ask the page, so that they hold markup and no Ruby: which
        # capabilities each part of the page lists, which partial draws a card, how a chip is written.
        # The partials reach it as +helpers+. The capabilities are the cards of {PortalCapabilities}, with
        # their text already escaped for HTML.
        module PortalHelpers
          # The partial that draws the graph card of a running capability, by how it is used.
          CARD_PARTIALS = {
            link: "capability_card_link",
            copy: "capability_card_copy",
            active: "capability_card_active",
          }.freeze

          # How each kind of capability is written as a chip.
          CHIP_TAGS = { link: "a", copy: "button", active: "div", inactive: "div" }.freeze

          # A chip of the sidebar: its element, written around the content the partial gives it.
          Chip = Data.define(:tag, :css, :attributes, :title) do
            # @return [String] the opening tag
            def opening = "<#{[tag, %(class="#{css}"), *attributes, %(title="#{title}")].join(" ")}>"

            # @return [String] the closing tag
            def closing = "</#{tag}>"
          end

          # The button of a layout preset of the graph: its preset, what it says and whether it starts pressed.
          LayoutChoice = Data.define(:preset, :label, :hint, :pressed) do
            # @return [String] the name of the preset
            def name = preset.name

            # @return [String] the partial of its icon
            def icon_partial = preset.icon_partial
          end

          # A capability as a partial sees it: its fields (+fetch+) and what the page does with it.
          class Capability
            # @param view [Hash] the card of the capability, escaped
            def initialize(view)
              @view = view
            end

            # @param key [Symbol] +:id+, +:capability+, +:adapter+, +:logo+, +:description+, +:state+,
            #   +:href+, +:fields+
            def fetch(key) = @view.fetch(key)

            # @return [Symbol] +:link+, +:copy+, +:active+ or +:inactive+
            def state = fetch(:state)

            # @return [Boolean] whether it opens a flyout with its connection details
            def detailed? = state == :copy

            # @return [String] the partial that draws its card in the graph
            def card_partial = CARD_PARTIALS.fetch(state)

            # @return [String] the id of its flyout
            def flyout_id = "flyout-#{fetch(:id)}"

            # @return [Chip]
            def chip
              Chip.new(
                tag: CHIP_TAGS.fetch(state),
                css: state == :inactive ? "chip chip-inactive" : "chip chip-active",
                attributes:,
                title: fetch(:description),
              )
            end

            private

            def attributes
              case state
              when :link
                [%(href="#{fetch(:href)}"), 'target="_blank"', 'rel="noopener noreferrer"']
              when :copy
                [
                  'type="button"',
                  %(data-flyout="#{flyout_id}"),
                  'aria-haspopup="dialog"',
                  %(aria-controls="#{flyout_id}"),
                ]
              when :inactive
                ['aria-disabled="true"']
              else []
              end
            end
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
            SectionKind.new(key: :apps, partial: "app_chip", local: :app),
            SectionKind.new(key: :running, partial: "chip", local: :cap),
            SectionKind.new(key: :available, partial: "chip", local: :cap),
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
              @apps = apps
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

            # @return [Array<Capability>] the ones that open a flyout with their connection details
            def detailed = @running.select(&:detailed?)
          end
        end
      end
    end
  end
end
