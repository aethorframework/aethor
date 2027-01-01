# frozen_string_literal: true

require_relative "../extensions"
require_relative "../pipeline/pack/profile_selection"
require_relative "../pipeline/pack/schema"
require_relative "../pipeline/pack/workspace/parser"
require_relative "../pipeline/product_root"
require_relative "../pipeline/runtime/discovery"
require_relative "../pipeline/runtime/platform_stack/container_drift"
require_relative "../pipeline/runtime/render_inputs"
require_relative "apps/app_resolver"
require_relative "apps/node_resolver"

module Aethor
  module Workspace
    # What the frame of +aethor status+ says about the workspace besides its containers: its name and profile, the
    # services it has with or without a container, the targets the extensions add, and what is behind (the containers
    # that run an older configuration, the inputs that moved since the render). Each read that fails gives
    # what is safe to show (the directory's name, the default profile, no service), since the frame only reports.
    module StatusFacts
      module_function

      # @return [String] the name of +workspace.yml+, or else the directory's
      def workspace_name
        Pipeline::Pack::Workspace::Parser.load.metadata.name
      rescue StandardError
        File.basename(Pipeline::ProductRoot.current.to_s)
      end

      # @return [String] the profile this machine selected, or the default one
      def profile
        Pipeline::Pack::ProfileSelection.read(Pipeline::ProductRoot.current.to_s) ||
          Pipeline::Pack::Schema::DEFAULT_PROFILE_NAME
      end

      # @return [Array<String>] the services of +workspace.yml+ and those of its stack
      def services
        Apps::AppResolver.names + Apps::NodeResolver.services
      rescue StandardError
        []
      end

      # @return [Array(String, Aethor::Extensions::TargetReport)] each target's name with its report
      def targets
        Aethor::Extensions.targets.map { |target| [target.name.to_s, target.report] }
      end

      # @param containers [Array<#service, #labels>]
      # @return [Array<String>] the services whose container runs an older configuration than the render gives
      def drifted(containers)
        drift = Pipeline::Runtime::PlatformStack::ContainerDrift
        drift.of_platform_stack(containers.to_h { |container| [container.service, drift.hash_in(container.labels)] })
      rescue StandardError
        []
      end

      # @return [Array<String>] the inputs that moved since the stack was rendered; none when it was not
      def moved
        path = Pipeline::Runtime::Discovery.default_compose_path
        path.file? ? Pipeline::Runtime::RenderInputs.changed(path) : []
      rescue StandardError
        []
      end

      # @param targets [Array(String, Aethor::Extensions::TargetReport)]
      # @return [String, nil] the address the first of the host's targets that has one offers
      def host_url(targets)
        targets.map { |_, report| report.view }.select(&:host?).filter_map(&:url).first
      end
    end
  end
end
