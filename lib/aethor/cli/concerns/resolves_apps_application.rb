# frozen_string_literal: true

require_relative "../../workspace/apps/app_resolver"
require_relative "../../workspace/apps/node_resolver"
require_relative "node_refusal"
require_relative "../../workspace/repositories/repository_catalog"

module Aethor
  module Cli
    module Concerns
      # Resolves the positional +APP+ argument of runtime and application commands.
      #
      # Included inside command +no_commands+ so it is not registered as a Thor verb.
      # - {#optional_application} (+up+, +down+, +restart+): +APP+, else the checkout
      #   around cwd, else +nil+ (the whole stack).
      # - {#required_application} (+shell+, +rebuild+, …): +APP+, else the checkout
      #   around cwd, else the only app of the workspace.
      # - {#named_application} (+status+): +APP+ only; +nil+ means every service.
      # - {#optional_node} (+up+, +down+, +restart+) and {#named_node} (+logs+) take the same as
      #   {#optional_application} and {#named_application}, and also a capability the stack runs: by its Compose
      #   service or by what it provides (+database+).
      # - {#application_and_args} (+exec+, +test+, …): a leading argument is the app
      #   only when it names a service of workspace.yml.
      # An +APP+ that workspace.yml does not list is an error.
      module ResolvesAppsApplication
        ERROR_SCOPE = "cli.commands.app.errors"

        private

        # @param app [String, nil]
        # @return [String, nil]
        # @raise [Thor::Error]
        def optional_application(app = nil)
          outcome = Aethor::Workspace::Apps::AppResolver.resolve(application: app)
          return if outcome == :outside

          application_from(outcome, app)
        end

        # @param node [String, nil] a service of workspace.yml or a capability of the stack
        # @return [String, nil] the Compose service; nil for the whole stack
        # @raise [Thor::Error]
        def optional_node(node = nil)
          outcome = Aethor::Workspace::Apps::NodeResolver.resolve(name: node)
          return if outcome == :outside

          node_from(outcome, node)
        end

        # @param node [String, nil] a service of workspace.yml or a capability of the stack
        # @return [String, nil] the Compose service; nil for every service
        # @raise [Thor::Error]
        def named_node(node)
          return if node.to_s.strip.empty?

          node_from(Aethor::Workspace::Apps::NodeResolver.resolve(name: node), node)
        end

        # @param app [String, nil]
        # @return [String]
        # @raise [Thor::Error]
        def required_application(app = nil)
          application_from(Aethor::Workspace::Apps::AppResolver.resolve_one(application: app), app)
        end

        # @param app [String, nil]
        # @return [String, nil]
        # @raise [Thor::Error]
        def named_application(app)
          return if app.to_s.strip.empty?

          required_application(app)
        end

        # @param args [Array<String>]
        # @return [Array(String, Array<String>)] the application and the remaining arguments
        # @raise [Thor::Error]
        def application_and_args(args)
          first, *rest = args
          return [required_application(first), rest] if Aethor::Workspace::Apps::AppResolver.known?(first)

          [required_application, args]
        end

        # @param service [String]
        # @return [String] absolute path of the cloned checkout
        # @raise [Thor::Error] when the application is listed but not cloned
        def checkout_path_for(service)
          repo = Aethor::Workspace::Repositories::RepositoryCatalog.present_entries.find do |entry|
            entry.name == service
          end
          raise Thor::Error, I18n.t("#{ERROR_SCOPE}.not_workspace", name: service) unless repo

          repo.absolute_path
        end

        # @param outcome [Array(Symbol, String), Symbol]
        # @param app [String, nil]
        # @return [String]
        # @raise [Thor::Error]
        def application_from(outcome, app)
          case outcome
          in [:ok, name] then name
          else raise_application_error(outcome, app)
          end
        end

        # @param outcome [Array(Symbol, String), Symbol]
        # @param node [String, nil]
        # @return [String]
        # @raise [Thor::Error]
        def node_from(outcome, node)
          case outcome
          in [:ok, name] then name
          else raise_node_error(outcome, node)
          end
        end

        # @param code [Symbol] +:unknown+, +:ambiguous+ or +:ambiguous_capability+
        # @param node [String, nil]
        # @raise [Thor::Error]
        def raise_node_error(code, node)
          message = NodeRefusal.message(code, node)
          return raise_application_error(code, node) unless message

          raise Thor::Error, message
        end

        # @param code [Symbol]
        # @param app [String, nil]
        # @raise [Thor::Error]
        def raise_application_error(code, app)
          names = Aethor::Workspace::Apps::AppResolver.names.join(", ")
          raise Thor::Error, I18n.t("#{ERROR_SCOPE}.#{code}", name: app, names:)
        end
      end
    end
  end
end
