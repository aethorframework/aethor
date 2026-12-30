# frozen_string_literal: true

require_relative "../../workspace/apps/app_resolver"
require_relative "../../workspace/apps/node_resolver"

module Aethor
  module Cli
    module Concerns
      # What a command that acts on a node of the stack says when {Workspace::Apps::NodeResolver} cannot name one.
      module NodeRefusal
        SCOPE = "cli.commands.app.errors"

        # The message of each refusal the node resolver makes.
        MESSAGES = { unknown: :unknown, ambiguous_capability: :ambiguous }.freeze

        module_function

        # @param code [Symbol] +:unknown+ or +:ambiguous_capability+
        # @param node [String, nil] what the user typed
        # @return [String, nil] the message; nil for any other refusal, which the application's own messages cover
        def message(code, node)
          kind = MESSAGES[code]
          kind && public_send(kind, node)
        end

        # @param node [String, nil]
        # @return [String] the services of workspace.yml and of the stack
        def unknown(node)
          I18n.t(
            "#{SCOPE}.unknown_node",
            name: node.to_s.strip,
            names: Workspace::Apps::AppResolver.names.join(", "),
            services: Workspace::Apps::NodeResolver.services.join(", "),
          )
        end

        # @param node [String, nil]
        # @return [String] the modules that provide it
        def ambiguous(node)
          name = node.to_s.strip
          choices = Workspace::Apps::NodeResolver.providers(name).join(", ")
          I18n.t("#{SCOPE}.ambiguous_capability", name:, choices:)
        end
      end
    end
  end
end
