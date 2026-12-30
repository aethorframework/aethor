# frozen_string_literal: true

require "aethor/pipeline/rendering/workspace_apps/portal_helpers"

# The nodes of the apps portal for the specs of its helpers, as the model lists them (escaped): the +view+ of a
# microservice or a capability, and the node a partial sees. A keyword overrides one of the fields of the view.
module PortalNodes
  Helpers = Aethor::Pipeline::Rendering::WorkspaceApps::PortalHelpers
  Field = Aethor::Pipeline::Rendering::WorkspaceApps::PortalConnection::Field

  module_function

  # @param id [String] its module
  # @param state [Symbol] +:link+, +:copy+, +:active+ or +:inactive+
  # @param overrides [Hash] the fields to set
  # @return [Hash] a capability of the model
  def capability_view(id, state, **overrides)
    {
      id:,
      state:,
      description: "About #{id}",
      href: nil,
      url: nil,
      capability: id.capitalize,
      adapter: "Adapter of #{id}",
      logo: "<svg>#{id}</svg>",
      fields: state == :copy ? [Field.new(label: "Host", value: "#{id}.localhost")] : [],
    }.merge(overrides)
  end

  # @param name [String]
  # @param overrides [Hash] the fields to set
  # @return [Hash] a microservice of the model
  def application_view(name, **overrides)
    {
      key: "app:#{name}",
      name: name.capitalize,
      description: "About #{name}",
      url: "https://#{name}.localhost",
      language: { name: "Ruby", version: nil, icon: "lang-ruby" },
    }.merge(overrides)
  end

  # @return [Helpers::Capability]
  def capability(id, state, **overrides) = Helpers::Capability.new(capability_view(id, state, **overrides))

  # @return [Helpers::Application]
  def application(name, **overrides) = Helpers::Application.new(application_view(name, **overrides))
end
