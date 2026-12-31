# frozen_string_literal: true

require "json"

require_relative "portal_helpers"
require_relative "portal_icon"
require_relative "portal_layouts"
require_relative "schema"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # The data of the apps portal, with no markup: what a page lists and says. The static page of the workspace
        # is rendered from it ({Locals}), and so can any other page that shows the same things, with its own markup.
        #
        # Every string is HTML-escaped and ready to insert; the logo of a capability is inline SVG. Nothing in it
        # links an asset, a CSS class or a DOM structure. A change to its shape bumps {SCHEMA_VERSION}.
        module PortalModel
          # The version of the shape of {Model}.
          SCHEMA_VERSION = 3

          # What the portal says and lists.
          #
          # - +texts+: the words of the page by name (+title+, +tagline+, +footer+, ...)
          # - +applications+: the workspace apps, each with +key+, +name+, +host+, +display_host+, +description+,
          #   +role+, +lifecycle+ and what a page says of any node: +kind+ (+"service"+), +icon+ (a key of the icons of
          #   aethor-design-system), +language+ (its +name+, +version+ or nil, and +icon+), +url+, +check+ (what its
          #   health check asks) and +details+ (label and value pairs)
          # - +capabilities+: the capability cards, each with +id+, +capability+, +adapter+, +logo+, +description+,
          #   +state+ (+:link+, +:copy+, +:active+ or +:inactive+), +href+, +fields+, +role+, +lifecycle+, and the same
          #   +kind+ (the capability), +icon+, +url+ (the +href+ of a card that opens), +check+ and +details+
          # - +header+: the +actions+ of the header, each with an +id+ and a +label+; the page draws the ones it knows
          #   (+"theme"+) and a consumer adds its own
          # - +sites+: the static sites the extensions offer, each with +name+, +url+, +host+, +description+,
          #   +lifecycle+, +status+ (nil when served), +command+ and +role+
          # - +lifecycle+, of every node (an application, a capability and a site): the Compose +service+ the verbs of
          #   the stack take (nil when none does) and +unmanaged+, why none does ({PortalLifecycle::REASONS}; nil
          #   when one does)
          # - +section_titles+: the title and the count label of each section, by +:apps+, +:running+,
          #   +:available+ and +:sites+
          # - +legend_roles+: the +name+ and +label+ of each role of the graph, from the top
          # - +labels+: the words of the controls (zoom, legend, sidebar)
          # - +layout_choices+: the +name+, +label+, +hint+ and +pressed+ of each layout of the graph
          # - +graph+: the nodes, the edges and the layouts, as parsed JSON
          Model = Data.define(
            :schema_version,
            :texts,
            :applications,
            :capabilities,
            :sites,
            :section_titles,
            :legend_roles,
            :labels,
            :layout_choices,
            :header,
            :graph,
          ) do
            # @return [Array<Hash>] the capabilities with an active adapter
            def running = capabilities.reject { |card| card.fetch(:state) == :inactive }

            # @return [Array<Hash>] the capabilities no active adapter provides
            def available = capabilities.select { |card| card.fetch(:state) == :inactive }
          end

          # The locals of the static page, derived from a {Model}.
          module Locals
            module_function

            # @param model [Model]
            # @return [Hash]
            def build(model)
              model.texts.merge(
                architecture_data: JSON.generate(model.graph).gsub("<", "\\u003c"),
                stylesheets: Schema::Templates.stylesheets,
                head_scripts: Schema::Scripts::HEAD,
                graph_scripts: Schema::Scripts::GRAPH,
                applications: model.applications,
                helpers: helpers(model),
                header: model.header,
                icon_svg: PortalIcon.method(:svg),
                section_titles: model.section_titles,
                legend_roles: model.legend_roles,
                layout_choices: layout_choices(model),
                **model.labels,
              )
            end

            # @param model [Model]
            # @return [PortalHelpers::Helpers]
            def helpers(model)
              PortalHelpers::Helpers.new(model.applications, model.running, model.available, sites: model.sites)
            end

            # @param model [Model]
            # @return [Array<PortalHelpers::LayoutChoice>]
            def layout_choices(model)
              model.layout_choices.map { |choice| layout_choice(choice) }
            end

            # @param choice [Hash] a layout choice of the model
            # @return [PortalHelpers::LayoutChoice]
            def layout_choice(choice)
              preset = PortalLayouts.all.find { |candidate| candidate.name == choice.fetch(:name) }
              PortalHelpers::LayoutChoice.new(preset:, **choice.slice(:label, :hint, :pressed))
            end
          end
        end
      end
    end
  end
end
