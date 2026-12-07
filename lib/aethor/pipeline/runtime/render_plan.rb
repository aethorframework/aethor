# frozen_string_literal: true

module Aethor
  module Pipeline
    module Runtime
      # How a compose artifact is (re)rendered before a runtime action.
      #
      # +refresh+ is +nil+ (auto-refresh +:up+/+:build+), +false+ (skip re-render, caller already
      # refreshed) or +true+ (force refresh). +install_ca+ opts into an OS trust-store install.
      class RenderPlan < Data.define(:refresh, :provision_tls, :install_ca)
        # Actions that must refresh compose so new workspace apps appear after clone.
        REFRESH_ACTIONS = %i[up build].freeze

        class << self
          # @param refresh [true, false, nil]
          # @param install_ca [Boolean]
          # @return [RenderPlan]
          def build(refresh:, install_ca:)
            new(refresh:, provision_tls: true, install_ca:)
          end
        end

        # @param action [Symbol, String]
        # @return [Boolean]
        def refresh?(action)
          case refresh
          when true, false then refresh
          else REFRESH_ACTIONS.include?(action.to_sym)
          end
        end

        # @return [Hash{Symbol => Symbol}] keyword arguments for the rendering engine
        def render_args
          { tls: tls_mode }
        end

        # @return [Symbol] +:skip+, +:provision+ or +:trust+
        def tls_mode
          return :skip unless provision_tls

          install_ca ? :trust : :provision
        end

        AUTO = new(refresh: nil, provision_tls: true, install_ca: false)
        # Always re-render, no OS trust-store install.
        FORCED = new(refresh: true, provision_tls: true, install_ca: false)
        # The caller already rendered: only ensure the artifact exists.
        RENDERED = new(refresh: false, provision_tls: true, install_ca: false)
        WITHOUT_TLS = new(refresh: nil, provision_tls: false, install_ca: false)
      end

      # Options for {Engine.execute_defaults} beyond +action+ and +services+.
      #
      # +volumes+ is +:keep+ or +:remove+ (for +:purge+ only).
      class ExecuteOptions < Data.define(:artifact_path, :volumes, :plan)
        def initialize(artifact_path: nil, volumes: :keep, plan: RenderPlan::AUTO)
          super
        end

        # Refreshes the artifact when the plan asks for it for +action+, otherwise ensures it exists.
        #
        # @param action [Symbol]
        # @param artifacts [#ensure!, #refresh!]
        # @return [ArtifactRef]
        def prepare(action, artifacts)
          return artifacts.ensure!(artifact_path:) unless plan.refresh?(action)

          artifacts.refresh!(artifact_path:, plan:)
        end

        # @param action [Symbol]
        # @param services [Array<String>]
        # @param path [String, Pathname] resolved artifact path
        # @return [ExecuteRequest]
        def request(action:, services:, path:)
          ExecuteRequest.new(action:, services:, artifact_path: path, volumes:)
        end
      end
    end
  end
end
