# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_architecture"

# Graphs of the apps portal for the layout specs: +PortalGraphs.build(nodes, links)+ with
# +nodes+ as +{ "id" => :app | :capability }+ and +links+ as +[[source, target], ...]+.
module PortalGraphs
  Architecture = Aethor::Pipeline::Rendering::WorkspaceApps::PortalArchitecture
  STACK_CAPABILITIES = {
    "traefik" => :capability,
    "postgres" => :capability,
    "mkcert" => :capability,
  }.freeze
  # What each card of these graphs provides, for the placements that read it.
  PROVIDES = {
    "traefik" => "ingress",
    "mkcert" => "tls",
    "postgres" => "database",
    "redis" => "cache",
    "rabbitmq" => "messaging",
    "prometheus" => "metrics",
  }.freeze

  module_function

  # @param nodes [Hash{String => Symbol}]
  # @param links [Array<Array<String>>]
  # @return [Architecture::Graph]
  def build(nodes, links = [])
    Architecture::Graph.new(
      nodes: nodes.map { |id, kind| Architecture::Node.new(id:, kind:, capability: PROVIDES[id]) },
      edges: links.map { |source, target| edge(source, target) },
    )
  end

  # @return [Architecture::Edge]
  def edge(source, target) = Architecture::Edge.new(source:, target:, label: "link", kind: :uses)

  # An ingress that routes to the apps, the apps use a database and the ingress requires a certificate.
  #
  # @param apps [Array<String>]
  # @param alone [Array<String>] capabilities with no link
  # @return [Architecture::Graph]
  def stack(*apps, alone: [])
    nodes = apps.to_h { |app| ["app:#{app}", :app] }.merge(STACK_CAPABILITIES, alone.to_h { |id| [id, :capability] })
    build(nodes, ingress_links(apps))
  end

  # @param apps [Array<String>]
  # @return [Array<Array<String>>]
  def ingress_links(apps)
    [%w[traefik mkcert]] + apps.flat_map { |app| [%W[traefik app:#{app}], %W[app:#{app} postgres]] }
  end
end
