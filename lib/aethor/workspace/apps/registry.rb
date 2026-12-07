# frozen_string_literal: true

require_relative "detector"
require_relative "init_steps/runtime"
require_relative "init_steps/bundler"
require_relative "init_steps/hooks"
require_relative "init_steps/containers"
require_relative "init_steps/app_boot"

module Aethor
  module Workspace
    module Apps
      # Maps project types to ordered capability classes for initialization.
      class Registry
        CAPABILITIES = {
          Detector::RAILS => [
            InitSteps::Runtime,
            InitSteps::Bundler,
            InitSteps::Hooks,
            InitSteps::Containers,
            InitSteps::AppBoot,
          ].freeze,
          Detector::UNKNOWN => [].freeze,
        }.freeze

        class << self
          # @param project_type [Symbol]
          # @return [Array<Class>] capability classes (may be empty)
          def capabilities_for(project_type)
            CAPABILITIES.fetch(project_type, [])
          end
        end
      end
    end
  end
end
